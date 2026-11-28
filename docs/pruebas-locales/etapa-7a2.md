# Pruebas locales — Parte 7A2: mapa del dueño y correcciones de letra grande

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Recuerda: las pruebas son solo en el **emulador**, y compilar es solo para instalar ahí. No se publica ningún APK.

## Qué trae esta parte

**Mapa del dueño** (al registrar o editar el hostal):
- Al elegir el distrito, el mapa se mueve a ese distrito.
- Botón **Mi ubicación** (arriba a la derecha del mapa): pone el pin donde está el teléfono.
- Si el pin queda lejos del distrito elegido, aparece un aviso con un triángulo y los km. **No impide guardar**: los centros de los distritos son aproximados y el administrador revisa la ubicación.

**Correcciones de tu reporte 7A-7B (letra grande):**
- **Mis reservas:** el código ya no queda a la derecha; pasa debajo del texto y las palabras no se parten.
- El mismo problema estaba en la lista de hostales del modo negocio (el estado a la derecha); también corregido.
- **Explorar:** "Llegada" y "Filtros" van uno debajo del otro y "Llegada: Ahora" se lee completo.
- **Reservar:** las líneas del total quedan alineadas a la izquierda.
- La prueba automática de letra grande ahora revisa que ninguna fila deje texto a la derecha. Así habría detectado lo de Mis reservas.

**Qué no cambió:** con letra grande, la etiqueta del campo en Recepción sigue cortándose ("Código de la re…"). Es el estilo estándar de los campos de Android y el campo se entiende igual.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter analyze` | Sin observaciones |
| `flutter test` | `+165 ~51`, todas aprobadas |
| App contra el servidor local | 51 aprobadas (incluye los centros de distrito) |
| Pruebas de la base | 319 aprobadas (5 nuevas) |
| Recorrido de negocio en navegador | 23 de 23 |

## Pasos

### 1. Trae, analiza, prueba y compila para el emulador

```
git switch main
git pull origin main
cd apps/mobile
flutter pub get
flutter analyze
flutter test
```

Esperado: `No issues found!` y `All tests passed!` con `+170 ~52` (el número ya incluye las partes 7C y 7D, que llegaron después).

### 2. Servidor local con la migración nueva

Esta parte trae una migración (`supabase/migrations/20261128090000_district_centers.sql`). Desde la raíz:

```
npm run server:start
npx supabase migration up
npm run db:test
npm run app:config:local -- 10.0.2.2
```

Esperado: `migration up` aplica `20261128090000_district_centers.sql` (o dice que no hay nada pendiente) y `db:test` termina en `Result: PASS`. Compila e instala la app contra `10.0.2.2` como siempre.

### 3. Pruebas a mano en el emulador

1. **El mapa va al distrito.** Modo negocio → Registrar mi hostal → distrito **San Isidro**: el mapa se mueve a San Isidro. Captura `reportes/etapa-7a2/01-mapa-distrito.png`.
2. **Mi ubicación lejos del distrito.** `adb emu geo fix -77.12 -12.05` (Callao) y toca **Mi ubicación** en el mapa: el pin va al Callao y aparece "El pin está a … km del centro de San Isidro…". Captura `02-aviso-pin.png`.
3. **Mi ubicación dentro del distrito.** `adb emu geo fix -77.035 -12.097` (San Isidro) y toca **Mi ubicación**: el aviso desaparece. No guardes ese hostal: vuelve atrás.
4. **Mi ubicación sin permiso.** Quita el permiso de ubicación a Al Paso y toca **Mi ubicación**: debe explicar que falta el permiso. Al terminar, déjalo como estaba.
5. **Letra grande** (letra al 200 % y pantalla agrandada, como en 7A-7B):
   - **Mis reservas:** el código debajo del texto, sin palabras partidas. Captura `03-mis-reservas-letra-grande.png`.
   - **Explorar:** "Llegada: Ahora" completo, con "Filtros" debajo. Captura `04-explorar-letra-grande.png`.
   - **Reservar:** el total alineado a la izquierda.
   - **Modo negocio:** la lista de hostales con el estado debajo del nombre.
   Al terminar, deja la letra y la pantalla como estaban.
6. **QR con la cámara (opcional).** Solo si el dueño está frente a la laptop y quiere ayudar: pídele que abra los controles del emulador (botón "…" → Camera o Virtual sensors) y mueva la cámara virtual hacia el cartel con el QR. Si no, anota "pendiente para un teléfono real".

### 4. Reporte

`reportes/etapa-7a2.md`, con una tabla de los pasos (pasó / falló / no se pudo) y las notas. Capturas en `reportes/etapa-7a2/`. Súbelo como siempre.
