/*
 * SootheFoot (Zensole) — ESP32 BLE Peripheral Firmware (Set A: BLE GATT)
 *
 * Hardware:
 *  - ESP32 DevKit / ESP32-S3
 *  - Foot pressure sensors (Toe, Ball, Arch, Heel analog channels via ADC1)
 *  - Vibration motors (PWM via MOSFET driver)
 *  - Heating pad (PWM via MOSFET driver + thermistor / software thermal cap)
 *
 * BLE GATT Profile:
 *  - Device Name: ZENSOLE_ESP32
 *  - Service UUID:        4fafc201-1fb5-459e-8fcc-c5c9c331914b
 *  - Control Char UUID:   abcd1234-5678-90ab-cdef-123456789abc (WRITE)
 *  - Sensor Char UUID:    abcd1235-5678-90ab-cdef-123456789abc (READ | NOTIFY, CCCD 0x2902)
 */

#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>

#define DEVICE_NAME            "ZENSOLE_ESP32"
#define SERVICE_UUID           "4fafc201-1fb5-459e-8fcc-c5c9c331914b"
#define CONTROL_CHAR_UUID      "abcd1234-5678-90ab-cdef-123456789abc"
#define SENSOR_CHAR_UUID       "abcd1235-5678-90ab-cdef-123456789abc"

// Hardware pin assignments
const int PIN_PRESSURE_TOE   = 32;
const int PIN_PRESSURE_BALL  = 33;
const int PIN_PRESSURE_ARCH  = 34;
const int PIN_PRESSURE_HEEL  = 35;
const int PIN_VIBRATION_PWM  = 25;
const int PIN_HEATER_PWM     = 26;

// PWM channels (ESP32 LEDC)
const int PWM_CH_VIBRATION   = 0;
const int PWM_CH_HEATER      = 1;
const int PWM_FREQ_HZ        = 5000;
const int PWM_RESOLUTION     = 8; // 0..255

// Timing & safety constants
const unsigned long SENSOR_INTERVAL_MS   = 500;   // 2 Hz notify cadence
const unsigned long FAILSAFE_TIMEOUT_MS  = 5000;  // Cut heater if disconnected > 5s
const float         MAX_SAFE_TEMP_C      = 45.0f;
const int           MA_WINDOW            = 4;     // Moving average window

BLEServer* pServer = nullptr;
BLECharacteristic* pControlChar = nullptr;
BLECharacteristic* pSensorChar = nullptr;

bool deviceConnected = false;
bool oldDeviceConnected = false;
unsigned long lastNotifyMs = 0;
unsigned long disconnectedAtMs = 0;

// Active therapy state
String currentMode = "Period";
String currentZone = "Toe";
float targetTempC = 38.0f;
int vibrationLevel = 0; // 0=Off, 1=Gentle, 2=Rhythmic, 3=Strong
bool therapyActive = false;

// Moving average buffers for 4 pressure zones
int maBuffers[4][MA_WINDOW] = {0};
int maIndex = 0;

int readSmoothedZone(int zoneIdx, int adcPin) {
  int raw = analogRead(adcPin); // 12-bit ADC: 0..4095
  int scaled = map(raw, 0, 4095, 0, 100);
  maBuffers[zoneIdx][maIndex] = constrain(scaled, 0, 100);

  long sum = 0;
  for (int i = 0; i < MA_WINDOW; i++) {
    sum += maBuffers[zoneIdx][i];
  }
  return (int)(sum / MA_WINDOW);
}

void applyActuators() {
  if (!therapyActive || !deviceConnected) {
    ledcWrite(PWM_CH_VIBRATION, 0);
    ledcWrite(PWM_CH_HEATER, 0);
    return;
  }

  // Vibration PWM duty cycle
  int vibDuty = 0;
  switch (vibrationLevel) {
    case 1: vibDuty = 90;  break; // Gentle
    case 2: vibDuty = ((millis() / 400) % 2 == 0) ? 170 : 40; break; // Rhythmic pulse
    case 3: vibDuty = 235; break; // Strong
    default: vibDuty = 0;  break;
  }
  ledcWrite(PWM_CH_VIBRATION, vibDuty);

  // Heater PWM duty cycle (capped at MAX_SAFE_TEMP_C)
  float clampedTemp = constrain(targetTempC, 30.0f, MAX_SAFE_TEMP_C);
  int heatDuty = map((int)(clampedTemp * 10), 300, 450, 40, 220);
  ledcWrite(PWM_CH_HEATER, heatDuty);
}

void parseControlCommand(const String& cmd) {
  Serial.print("[BLE RX] ");
  Serial.println(cmd);

  // Supports compact key=value format: MODE=Period;TEMP=38.0;VIB=1;ZONE=Toe;ON=1
  if (cmd.indexOf("MODE=") >= 0) {
    int start = cmd.indexOf("MODE=") + 5;
    int end = cmd.indexOf(';', start);
    currentMode = (end > start) ? cmd.substring(start, end) : cmd.substring(start);
  }
  if (cmd.indexOf("TEMP=") >= 0) {
    int start = cmd.indexOf("TEMP=") + 5;
    int end = cmd.indexOf(';', start);
    String val = (end > start) ? cmd.substring(start, end) : cmd.substring(start);
    targetTempC = constrain(val.toFloat(), 30.0f, MAX_SAFE_TEMP_C);
  }
  if (cmd.indexOf("VIB=") >= 0) {
    int start = cmd.indexOf("VIB=") + 4;
    int end = cmd.indexOf(';', start);
    String val = (end > start) ? cmd.substring(start, end) : cmd.substring(start);
    vibrationLevel = constrain(val.toInt(), 0, 3);
  }
  if (cmd.indexOf("ZONE=") >= 0) {
    int start = cmd.indexOf("ZONE=") + 5;
    int end = cmd.indexOf(';', start);
    currentZone = (end > start) ? cmd.substring(start, end) : cmd.substring(start);
  }
  if (cmd.indexOf("ON=") >= 0) {
    int start = cmd.indexOf("ON=") + 3;
    int end = cmd.indexOf(';', start);
    String val = (end > start) ? cmd.substring(start, end) : cmd.substring(start);
    therapyActive = (val.toInt() == 1);
  }

  applyActuators();
}

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer* server) override {
    deviceConnected = true;
    disconnectedAtMs = 0;
    Serial.println("[BLE] Central connected");
  }

  void onDisconnect(BLEServer* server) override {
    deviceConnected = false;
    disconnectedAtMs = millis();
    Serial.println("[BLE] Central disconnected — fail-safe engaged");
    applyActuators();
  }
};

class ControlCharCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* characteristic) override {
    String value = characteristic->getValue().c_str();
    if (value.length() > 0) {
      parseControlCommand(value);
    }
  }
};

void setup() {
  Serial.begin(115200);
  Serial.println("Booting SootheFoot (Zensole) BLE Firmware...");

  ledcSetup(PWM_CH_VIBRATION, PWM_FREQ_HZ, PWM_RESOLUTION);
  ledcAttachPin(PIN_VIBRATION_PWM, PWM_CH_VIBRATION);
  ledcSetup(PWM_CH_HEATER, PWM_FREQ_HZ, PWM_RESOLUTION);
  ledcAttachPin(PIN_HEATER_PWM, PWM_CH_HEATER);

  ledcWrite(PWM_CH_VIBRATION, 0);
  ledcWrite(PWM_CH_HEATER, 0);

  BLEDevice::init(DEVICE_NAME);
  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new ServerCallbacks());

  BLEService* pService = pServer->createService(SERVICE_UUID);

  pControlChar = pService->createCharacteristic(
    CONTROL_CHAR_UUID,
    BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_WRITE_NR
  );
  pControlChar->setCallbacks(new ControlCharCallbacks());

  pSensorChar = pService->createCharacteristic(
    SENSOR_CHAR_UUID,
    BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY
  );
  pSensorChar->addDescriptor(new BLE2902()); // CCCD 0x2902 for BLE notifications

  pService->start();

  BLEAdvertising* pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(true);
  pAdvertising->setMinPreferred(0x06);
  BLEDevice::startAdvertising();

  Serial.println("[BLE] Advertising as ZENSOLE_ESP32");
}

void loop() {
  unsigned long now = millis();

  // Fail-safe: ensure therapy stops if disconnected beyond timeout
  if (!deviceConnected && disconnectedAtMs > 0 && (now - disconnectedAtMs >= FAILSAFE_TIMEOUT_MS)) {
    therapyActive = false;
    applyActuators();
  }

  // Re-start advertising after disconnect
  if (!deviceConnected && oldDeviceConnected) {
    delay(250);
    pServer->startAdvertising();
    Serial.println("[BLE] Restarted advertising");
    oldDeviceConnected = deviceConnected;
  }
  if (deviceConnected && !oldDeviceConnected) {
    oldDeviceConnected = deviceConnected;
  }

  // Keep rhythmic vibration pulsing smoothly when connected
  if (deviceConnected && therapyActive && vibrationLevel == 2) {
    applyActuators();
  }

  // Read smoothed pressure zones and notify app at 2 Hz
  if (deviceConnected && (now - lastNotifyMs >= SENSOR_INTERVAL_MS)) {
    lastNotifyMs = now;

    int toe  = readSmoothedZone(0, PIN_PRESSURE_TOE);
    int ball = readSmoothedZone(1, PIN_PRESSURE_BALL);
    int arch = readSmoothedZone(2, PIN_PRESSURE_ARCH);
    int heel = readSmoothedZone(3, PIN_PRESSURE_HEEL);
    maIndex = (maIndex + 1) % MA_WINDOW;

    // Compact JSON payload: toe, ball, arch, heel, temp, battery
    String payload = "{\"z\":[";
    payload += String(toe) + "," + String(ball) + "," + String(arch) + "," + String(heel);
    payload += "],\"t\":" + String(targetTempC, 1);
    payload += ",\"bat\":88}";

    pSensorChar->setValue(payload.c_str());
    pSensorChar->notify();

    Serial.print("[BLE TX] ");
    Serial.println(payload);
  }
}

