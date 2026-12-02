# Carrito Tracker

App Android (Flutter) para **rastrear por GPS en tiempo real** los vehículos y carritos de reparto de Llama Gas.

- El empleado inicia sesión con su usuario SAP.
- La app detecta el vehículo y la sucursal que tiene asignados.
- Al pulsar **"Iniciar ruta"**, un *Foreground Service* envía la posición al backend cada ~2 s, o cuando el equipo se mueve más de 3 m. Sigue funcionando con la pantalla apagada.
- Muestra los viajes asignados en el TMS y permite iniciarlos y finalizarlos.

Cada sucursal tiene polígonos o zonas donde debe estar el vehículo; los controla el backend.

- **Rama de trabajo:** `main`
- **Backend / panel web:** https://github.com/mauriciochavezpe/tms-system (rama `v1.1`): API de tracking (`/api/devices`) y TMS (`/api/tms`)

```bash
git clone https://github.com/mauriciochavezpe/carrito_tracker.git
cd carrito_tracker
```

## Requisitos

- Flutter con Dart SDK `>=3.0.0 <4.0.0`
- Android SDK y un dispositivo físico (el GPS en segundo plano no se prueba bien en el emulador)
- El backend de tracking/TMS corriendo

## Configuración

La URL del backend está en `lib/core/constants.dart`:

```dart
const String kTrackingBackend = "http://192.168.221.3:3012"; // desarrollo: IP de tu PC en la red WiFi
```

- **Desarrollo:** pon la IP local de la PC donde corre `tms-system` (puerto `3012`, o el que uses).
- **Producción:** cambia la URL por la del servidor antes de compilar.

## Levantar la app

```bash
flutter pub get
flutter run
```

En el primer arranque, acepta todos los permisos: ubicación **"Permitir siempre"**, notificaciones e ignorar la optimización de batería. Sin ellos, el rastreo se corta en segundo plano.

## Build

```bash
flutter build apk --release
```

## Endpoints que consume

| Endpoint | Uso |
|---|---|
| `POST /api/branch-token/token` | Login SAP, datos del empleado (OHEM) y vehículos (TRANSPORTE) |
| `POST /api/devices/{empId}/register` | Registro del dispositivo |
| `POST /api/devices/{id}/position` | Envío de la posición GPS |
| `POST /api/tms/login`, `/api/tms/refresh` | Autenticación del TMS |
| `GET /api/tms/mis-viajes` | Viajes asignados |
| `PATCH /api/tms/viajes/{id}/iniciar` / `finalizar` | Iniciar o finalizar un viaje |

## Estructura

```
lib/
├── main.dart                 # Arranque + SplashGate
├── core/
│   ├── constants.dart        # URL del backend, colores, helpers
│   ├── theme.dart
│   └── models/               # session, vehicle, sucursal, token, viaje
├── services/
│   ├── api_service.dart      # Endpoints SAP (branch-token)
│   ├── tms_api_service.dart  # Endpoints TMS
│   ├── foreground_service.dart # Bucle de GPS en segundo plano
│   └── storage_service.dart  # Sesión y tokens (SharedPreferences)
└── ui/screens/               # splash, login, home (mapa), viajes
```

## Documentación

- `DEFINICION.md`: definición del proyecto, flujo completo y origen (se recuperó desde un APK).
- `base_ui.md`: guía visual (colores y tipografía).
