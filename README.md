# Smart Insole Application — *SootheFoot (Zensole)*

A Flutter-based wearable wellness application designed to interface over **Bluetooth Low Energy (BLE)** with an ESP32-powered smart insole and stream plantar pressure analytics to **SAP HANA Cloud**. Developed as a prototype for the **SAP Hackfest**, focusing on period and pregnancy comfort, everyday foot fatigue relief, and cloud-backed pressure analytics.

---

## Project Overview

**SootheFoot (Zensole)** pairs a smart insole prototype (ESP32, foot-zone pressure sensors, vibration motors, heating pad, and battery on a foam sole) with a cross-platform Flutter mobile app:

- **Low-latency local control over BLE:** Comfort controls (wellness mode, target temperature, vibration intensity, and acupoint focus) work locally with millisecond responsiveness and no internet dependency.
- **Live pressure telemetry:** The ESP32 samples four foot zones (Toe, Ball, Arch, Heel), applies moving-average smoothing, and pushes readings to the app at **2 Hz** via BLE GATT notifications.
- **Multi-user profiles (up to 3 users):** Stores personalized 5×5 pressure baselines and comfort preferences, matching incoming readings against saved profiles.
- **SAP HANA Cloud analytics:** Session batches and zone-level readings are uploaded to a Node.js Express API backed by **SAP HANA Cloud** column tables for aggregation and trend analysis.

---

## Key Features

- **BLE GATT Connectivity (`flutter_blue_plus`):**
  - Scans and connects to the `ZENSOLE_ESP32` peripheral (`Service UUID: 4fafc201-1fb5-459e-8fcc-c5c9c331914b`).
  - Writes compact therapy commands (`MODE=...;TEMP=...;VIB=...;ZONE=...;ON=...`) to the Control characteristic (`abcd1234-5678-90ab-cdef-123456789abc`).
  - Subscribes via CCCD (`0x2902`) to the Sensor Notify characteristic (`abcd1235-5678-90ab-cdef-123456789abc`) for 2 Hz JSON/CSV pressure packets, with bounded auto-reconnect (`reconnecting` state) and Android 12+ / iOS BLE permissions.
  - **Why BLE over Classic Bluetooth (SPP):** Lower power draw on a wearable battery, native iOS CoreBluetooth support (SPP is unsupported on iOS without MFi), structured GATT characteristics instead of an unframed serial stream, and compatibility with ESP32-S3/C3 chips.
- **Interactive Therapy Controls & Heatmap:**
  - Wellness modes (`Period`, `Pregnancy`, `Normal`), temperature slider (`30°C–45°C`), vibration intensity (`Off`, `Gentle`, `Rhythmic`, `Strong`), acupoint heat focus (`Toe`, `Arch`, `Heel`), and a live 5×5 smoothed pressure heatmap (with simulation fallback when hardware is disconnected).
- **SAP HANA Cloud Backend & Offline Batch Sync:**
  - Express + `@sap/hana-client` REST service ([index.js](index.js)) with column-oriented tables in [hana/schema.sql](hana/schema.sql) (`Users`, `PressureSessions`, `FootReadings`).
  - `SharedPreferences`-backed offline queue in the Flutter app buffers readings when offline and flushes in batches of 5 (or on manual sync) to `/sessions/batch`.
  - Column-store analytical queries (`GET /analytics`) compute average and peak pressure by foot zone and session usage by wellness mode.

---

## Technologies Used

| Layer | Tech Stack |
| :--- | :--- |
| **Mobile App** | Flutter, Dart, `Provider` (`AppProvider`, `BluetoothService`) |
| **Bluetooth** | Bluetooth Low Energy (BLE GATT) via `flutter_blue_plus` |
| **Embedded Firmware** | ESP32 Arduino (`BLEDevice.h`, `BLEServer.h`, `BLE2902.h`, LEDC PWM, 5s disconnect fail-safe) |
| **Backend API** | Node.js, Express, `@sap/hana-client`, `dotenv`, `cors` |
| **Database & Analytics** | SAP HANA Cloud (Column Store: `Users`, `PressureSessions`, `FootReadings`) |
| **Local Persistence & UI** | `http`, `shared_preferences`, `fl_chart`, `Inter` font |

---

## Directory Structure

```text
soothefoot/
├── android/                                  # AndroidManifest with BLE scan/connect permissions
├── ios/                                      # Info.plist with NSBluetoothAlwaysUsageDescription
├── firmware/
│   └── soothefoot_esp32_ble/
│       └── soothefoot_esp32_ble.ino          # ESP32 BLE GATT server, ADC smoothing, PWM & fail-safe
├── hana/
│   └── schema.sql                            # SAP HANA Cloud COLUMN TABLE definitions & analytics SQL
├── lib/
│   ├── main.dart                             # App bootstrap, Provider wiring, BLE stream binding
│   ├── models/user_profile.dart              # UserProfile, MassagePreference, SessionLog models
│   ├── providers/app_provider.dart           # Therapy state, moving average filter, profile matching
│   ├── screens/                              # Dashboard, Simulation & Analytics, Profiles, Settings
│   ├── services/
│   │   ├── bluetooth_service.dart            # BLE GATT scan, connect, reconnect, notify & write
│   │   └── api_service.dart                  # SAP HANA REST client & offline batch queue
│   ├── theme/app_theme.dart                  # Material 3 theme & palette
│   ├── utils/pressure_utils.dart             # Grid expansion, moving average, Euclidean matching
│   └── widgets/                              # Mode, temperature, vibration, acupoint & heatmap widgets
├── test/widget_test.dart                     # BLE packet parser, smoothing & widget render tests
├── index.js                                  # Node.js Express + SAP HANA Cloud API server
├── package.json                              # Backend dependencies
└── pubspec.yaml                              # Flutter dependencies
```

---

## How to Run

### 1. SAP HANA Cloud Backend
1. Run [hana/schema.sql](hana/schema.sql) in your SAP HANA Cloud SQL console to create `"Users"`, `"PressureSessions"`, and `"FootReadings"`.
2. Configure `.env` with `HANA_HOST`, `HANA_PORT`, `HANA_USER`, `HANA_PASSWORD`, `HANA_SCHEMA`, and `PORT` (default `4000`).
3. Start the API server:
   ```bash
   cd soothefoot
   npm install
   npm start
   ```

### 2. Flutter Mobile App
```bash
cd soothefoot
flutter pub get
flutter run
```
- Configure the backend URL in **Settings → Configure Backend URL** (defaults to `http://10.0.2.2:4000` for Android emulator; use your LAN IP on a physical phone).
- Run unit and widget tests:
  ```bash
  flutter test
  flutter analyze
  ```

### 3. ESP32 BLE Firmware (Hardware Prototype)
Open [firmware/soothefoot_esp32_ble/soothefoot_esp32_ble.ino](firmware/soothefoot_esp32_ble/soothefoot_esp32_ble.ino) in Arduino IDE / PlatformIO, select your ESP32 board, and flash. Monitor UART logs at `115200` baud and tap the Bluetooth icon in the app to scan and connect to `ZENSOLE_ESP32`.

---

## Developer & Attribution

**Interface, BLE & Cloud Integration Developer:**  
[Vaibhav Sharma](mailto:sharma31stmay@gmail.com)

> **Note:** I built the Flutter application, BLE GATT integration, and SAP HANA Cloud backend integration. The product concept, sole assembly, and hardware prototyping were a collaborative SAP Hackfest team effort.

---

## License & Disclaimer

This project is for prototype and educational purposes under the SAP Hackfest program and is not licensed for commercial distribution. Miniaturized flexible PCB layout and clinical thermal encapsulation were scoped at concept/presentation level only.
