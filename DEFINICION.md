# Carrito Tracker — Definición del Proyecto

## Origen
Proyecto recuperado desde `base.apk` (build debug) mediante extracción del `kernel_blob.bin`.
APK original: `C:\Users\proyecto4\OneDrive - LLAMA GAS S.A\Documentos\GitHub\base.apk`
Desarrollador original: JorgeTerrones (`C:/Users/JorgeTerrones/Documents/GitHub/carrito_tracker`)

---

## ¿Qué hace la app?

App Android de **rastreo GPS en tiempo real** de vehículos/carritos de Llama Gas.
- El empleado inicia sesión con su email/contraseña SAP.
- El sistema detecta los vehículos asignados al empleado (tabla TRANSPORTE/OHEM de SAP via API).
- Al presionar "Iniciar Ruta", un **Foreground Service** se activa y transmite la posición GPS al backend cada ~2 segundos o cuando el dispositivo se mueve >3 metros.
- El mapa muestra la posición en tiempo real con un marcador de brújula animado.
- El servicio sigue corriendo con la pantalla apagada (wake lock + wifi lock).

---

## Arquitectura

```
lib/
├── main.dart                  # Entry point: init + SplashGate
├── core/
│   ├── constants.dart         # URLs, colores, helpers globales
│   ├── theme.dart             # AppTheme (Material3, Inter font)
│   └── models/
│       ├── session_info.dart  # Usuario logueado + vehículo seleccionado
│       ├── vehicle_info.dart  # Datos del vehículo (placa, codigoUnidad, sucursal)
│       ├── sucursal_info.dart # Sucursal (pkSucursal, nombre, code)
│       └── token_info.dart    # JWT token + expiración
├── services/
│   ├── api_service.dart       # BranchTokenApi: POST al endpoint SAP
│   ├── foreground_service.dart# CarritoLocationTaskHandler: GPS loop
│   └── storage_service.dart   # Store + TokenManager (SharedPreferences)
└── ui/screens/
    ├── splash_screen.dart     # SplashGate: boot, carga sesión
    ├── login_screen.dart      # LoginPage: email/pass → OHEM → vehiculos
    └── home_screen.dart       # TrackerHome: mapa + controles tracking
```

---

## Flujo principal

```
main() → SplashGate._boot()
         ├── TokenManager.loadFromPrefs()
         ├── Store.loadSession()
         │   ├── sesión válida → TrackerHome
         │   └── no sesión    → LoginPage
         │
LoginPage._doLogin()
  1. POST /api/branch-token/token?includeToken=1  →  tokenInfo
  2. POST /api/branch-token/token (table: OHEM, search: empId)  →  datos empleado
  3. POST /api/branch-token/token (table: TRANSPORTE)  →  lista vehículos
  4. Store.saveSession(SessionInfo) + Store.saveTokens(...)
  5. Navigator → TrackerHome
         │
TrackerHome._start()
  1. TokenManager.ensureFresh()
  2. POST /api/devices/{empId}/register   (registro en backend GPS)
  3. FlutterForegroundTask.saveData(...)  (pasa datos al isolate)
  4. FlutterForegroundTask.startService() → CarritoLocationTaskHandler
         │
CarritoLocationTaskHandler (isolate)
  onStart()    → GPS stream + _tryRegisterOnce()
  onRepeatEvent() cada 1s → heartbeat si diffSec >= _heartbeatSec
  _maybeSend() → POST /api/devices/{empId}/position
  sendDataToMain({lat, lng, heading, status}) → UI update
```

---

## APIs y Endpoints

| Endpoint | Método | Uso |
|---|---|---|
| `https://apiconsultas.llamagas.nubeprivada.biz/api/branch-token/token` | POST | Token, OHEM, SUCURSALES, TRANSPORTE |
| `https://serviciosapi.llamagas.nubeprivada.biz/api/devices/{empId}/register` | POST | Registra el dispositivo |
| `https://serviciosapi.llamagas.nubeprivada.biz/api/devices/{empId}/position` | POST | Envía posición GPS |

**Clave de branch:** `Llamagas1234$$` (en `constants.dart`)

### Request de posición (body JSON):
```json
{
  "lat": -12.046374,
  "lng": -77.042793,
  "accuracy": 5.0,
  "speed": 2.1,
  "heading": 90.0,
  "timestamp": 1720000000,
  "reason": "stream",
  "sucursalCode": "001",
  "sucursalNombre": "Lima",
  "pk_Sucursal": 1
}
```

---

## Modelos de datos

### SessionInfo
```dart
loggedIn, empId, email, fullName,
modules[], vehicles[], selectedVehicle?,
pkSucursal, sucursalNombre, sucursalCode
```

### VehicleInfo
```dart
codigoUnidad, placa, tipoUnidad,
driverEmpId, pkSucursal
```

### SucursalInfo
```dart
pkSucursal, nombre, code
```

### TokenInfo
```dart
token (JWT), exp (epoch secs), expiresInSec
```

---

## Dependencias (pubspec.yaml)

```yaml
flutter_foreground_task: ^latest   # Foreground service GPS
geolocator: ^latest                # GPS stream
flutter_map: ^latest               # Mapa OpenStreetMap
latlong2: ^latest                  # LatLng helpers
http: ^latest                      # HTTP client
shared_preferences: ^latest        # Persistencia local
google_fonts: ^latest              # Inter, Outfit, RobotoMono
package_info_plus: ^latest         # Info del paquete
path_provider: ^latest             # Paths del sistema
```

---

## Configuración GPS (foreground_service.dart)

| Parámetro | Default | Descripción |
|---|---|---|
| `_minSendMs` | 2000 ms | Mínimo entre envíos |
| `_distanceFilterM` | 3 m | Filtro de distancia GPS stream |
| `_heartbeatSec` | 10 s | Heartbeat si no hubo movimiento |
| `_heartbeatInterval` | 1000 ms | Tick del onRepeatEvent |

---

## Tema visual

```dart
kBrand     = Color(0xFF4C365B)   // Violeta oscuro Llama Gas
kBg        = Color(0xFFF7F6FA)   // Fondo casi blanco
kCard      = Colors.white
kBrandSoft = Color(0xFFF1ECF4)   // Violeta muy suave
kTextStrong= Color(0xFF1F1A24)   // Negro cálido
```
Fuente principal: **Inter** (Google Fonts). Títulos: **Outfit**. Mono: **RobotoMono**.

---

## Mapa (flutter_map)

- Tiles: OpenStreetMap (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`)
- User-agent: `com.llamagas.carrito_tracker`
- Zoom inicial: 16.0
- Bounds Perú: `(-0.038,-81.328)` → `(-18.350,-68.650)`
- Marcador: `_LocationMarker` con `_BeamPainter` (cono de luz apuntando al heading)
- Auto-center desactivable con gesto del usuario

---

## Pasos para levantar

1. **Instalar dependencias:**
   ```bash
   flutter pub get
   ```

2. **Configurar permisos Android** (`android/app/src/main/AndroidManifest.xml`):
   - `ACCESS_FINE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`
   - `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`
   - `WAKE_LOCK`, `RECEIVE_BOOT_COMPLETED`

3. **Conectar dispositivo Android** con USB Debugging o usar emulador.

4. **Correr:**
   ```bash
   flutter run
   ```

5. **Para build release:**
   ```bash
   flutter build apk --release
   ```
   El APK se genera en `build/app/outputs/flutter-apk/app-release.apk`
