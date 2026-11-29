# Pruebas locales — Parte 8A: avisos dentro de la app

**Para:** el agente que trabaja en la laptop del dueño.
**De:** el agente de la nube.

Solo emulador. Compilar es solo para instalar ahí; no se publica ningún APK.

## Qué trae esta parte

- **Campana de avisos** arriba a la derecha en Explorar, Reservas y el modo negocio, con el número de avisos sin leer. Solo aparece con sesión.
- **Pantalla de avisos:** al abrirla, los avisos quedan leídos. Tocar un aviso de reserva lleva a la reserva; un aviso para el hostal lleva a Recepción.
- **Qué avisos llegan:**
  - Cliente: reserva confirmada (con el código), cancelada por el hostal (con el motivo), vencida sin pago, "no llegó", reembolso (con el monto) y recordatorio 30 minutos antes de la llegada.
  - Hostal, dueño y recepcionistas: reserva nueva y reserva cancelada por el cliente.
- Sin notificaciones push todavía: con la app abierta, la campana revisa cada minuto y al volver a la app.
- **Migración nueva:** `20261129090000_notifications.sql`.

## Qué ya comprobó el agente de la nube

| Comprobación | Resultado |
|---|---|
| `flutter test` | `+182 ~52`, todas aprobadas (7 nuevas de avisos) |
| Pruebas de la base | todas aprobadas (17 nuevas de avisos) |
| App contra el servidor local | `+53` (1 nueva: pagar avisa a la cliente y al hostal) |
| Recorridos en navegador | cuentas 9/9, negocio 23/23 |

## Pasos

### 1. Trae y prueba

```
git switch main
git pull origin main
cd apps/mobile
flutter pub get
flutter analyze
flutter test
cd ../..
npm run server:start
npx supabase migration up
npm run db:test
cd apps/mobile
flutter test --tags server --dart-define-from-file=config/server.local.json --dart-define-from-file=config/server.admin.local.json
cd ../..
```

Esperado: `No issues found!`; `flutter test` con `All tests passed!` (el número exacto está en `TRASPASO.md`, porque pueden haber llegado partes nuevas); `migration up` aplica `20261129090000_notifications.sql`; `db:test` en `Result: PASS`; contra el servidor, `All tests passed!`.

### 2. En el emulador, con dos cuentas (dueña y cliente)

Instala la app contra `10.0.2.2`, como siempre.

1. **Sin sesión no hay campana** en Explorar.
2. **Reserva nueva:** con la cuenta cliente, reserva "Ahora" en tu hostal de prueba y paga en la pasarela demo. Vuelve a Explorar: la campana muestra **1**. Ábrela: "Reserva confirmada", con el nombre del hostal, la hora en horario de Lima y el código. Captura `reportes/etapa-8a/01-avisos-cliente.png`. Vuelve atrás: la campana ya no tiene número.
3. **Lado del hostal:** cierra sesión y entra con la dueña. En el modo negocio, la campana muestra el aviso "Nueva reserva" con el tipo de cuarto, la hora y el código. Tócalo: abre Recepción. Captura `02-avisos-hostal.png`.
4. **Cancelación con motivo:** con la dueña, en Reservas del hostal, cancela esa reserva con el motivo "Prueba de avisos". Entra con la cliente: debe tener "Reserva cancelada" con "Motivo: Prueba de avisos", y "Te devolvimos S/ …". Captura `03-cancelacion.png`.
5. **Cancelación de la cliente:** con la cliente, haz otra reserva para dentro de 3 horas, págala y cancélala desde la app. La cliente recibe "Te devolvimos…", pero no "Reserva cancelada" (la canceló ella). Entra con la dueña: tiene "Reserva cancelada".
6. **Recordatorio (opcional):** con la cliente, reserva para dentro de **1 hora y 10 minutos** y págala. A los 40 minutos, aproximadamente, debe llegar "Tu reserva empieza pronto". Si no puedes esperar, anótalo como no probado.
7. **La campana se actualiza sola:** con la cliente en Explorar y la app abierta, provoca un aviso desde la otra cuenta (por ejemplo, con la dueña cancela una reserva usando `npm run admin:review` o el panel, si es más fácil) y espera hasta un minuto: el número aparece sin tocar nada. Si es difícil de armar, anótalo como no probado.

### 3. Reporte

`reportes/etapa-8a.md`, con una tabla de los pasos (pasó / falló / no se pudo) y las capturas en `reportes/etapa-8a/`. Súbelo como siempre.
