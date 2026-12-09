#!/usr/bin/env bash
# Revisa un APK de Al Paso (parte 9H): paquete, nombre, número de compilación,
# que no sea de depuración, firma y permisos. Lo usan la automatización
# (.github/workflows/ci.yml y demo.yml) y se puede correr en cualquier
# computadora con el SDK de Android.
#
# Uso: bash tools/apk-check.sh <apk> <paquete> <nombre> <compilación> [firma]
#   [firma]: texto que debe tener el certificado, por ejemplo "CN=Al Paso CI".
set -euo pipefail

if [ $# -lt 4 ]; then
  echo "Uso: bash tools/apk-check.sh <apk> <paquete> <nombre> <compilación> [firma]" >&2
  exit 2
fi
apk=$1
package=$2
label=$3
build=$4
signer=${5:-}

sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
tools=$(ls -d "$sdk"/build-tools/* 2>/dev/null | sort -V | tail -1)
if [ -z "$tools" ]; then
  echo "No encontré build-tools del SDK de Android (ANDROID_HOME)." >&2
  exit 2
fi

fail=0
problem() {
  echo "ERROR: $1"
  fail=1
}

badging=$("$tools/aapt2" dump badging "$apk")
line=$(grep "^package:" <<<"$badging")
echo "$line"
grep -q "name='$package'" <<<"$line" || problem "el paquete debía ser $package"
grep -q "versionCode='$build'" <<<"$line" || problem "el número de compilación debía ser $build"
grep -q "^application-label:'$label'$" <<<"$badging" || problem "el nombre debía ser \"$label\""
grep -q "^application-debuggable" <<<"$badging" && problem "es una compilación de depuración"
grep "^minSdkVersion\|^sdkVersion\|^targetSdkVersion" <<<"$badging" || true

# Solo los permisos que explica docs/tiendas/FICHA-TIENDAS.md:
# - Estado de la red: lo agrega el lector de QR (ML Kit de Google). Android lo
#   da sin preguntar y solo dice si hay conexión.
# - El último lo agrega AndroidX para sus avisos internos y nadie más puede
#   usarlo.
allowed="android.permission.INTERNET
android.permission.ACCESS_NETWORK_STATE
android.permission.ACCESS_COARSE_LOCATION
android.permission.ACCESS_FINE_LOCATION
android.permission.CAMERA
$package.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"
permissions=$("$tools/aapt2" dump permissions "$apk" |
  sed -n "s/^uses-permission: name='\([^']*\)'.*/\1/p" | sort -u)
echo "Permisos:"
sed 's/^/  /' <<<"$permissions"
extra=$(comm -23 <(echo "$permissions") <(sort -u <<<"$allowed"))
[ -z "$extra" ] || problem "permisos que no están en la lista: $(tr '\n' ' ' <<<"$extra")"

certs=$("$tools/apksigner" verify --print-certs "$apk")
grep "certificate DN" <<<"$certs"
if [ -n "$signer" ]; then
  grep -q "certificate DN: .*$signer" <<<"$certs" || problem "la firma debía ser \"$signer\""
fi
grep -q "CN=Android Debug" <<<"$certs" && echo "AVISO: firmado con la llave de depuración"

size=$(stat -c %s "$apk")
echo "Tamaño: $((size / 1024 / 1024)) MB ($size bytes)"

if [ "$fail" -ne 0 ]; then
  exit 1
fi
echo "APK correcto."
