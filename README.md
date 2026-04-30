# 🚗 RoadPulse Capture (iOS)

RoadPulse Capture is an iOS SwiftUI app designed to collect high-quality motion data from vehicles to support pothole detection and road surface analysis.

It captures accelerometer + gravity data, tags it with GPS, and exports structured NDJSON datasets for offline analysis and model development.

---

## ✨ Features

- 📊 **Real-time motion graph**
  - Adjustable time window
  - Adjustable Y-axis scale (g-force)

- 📍 **GPS tagging**
  - Each event includes latitude & longitude
  - Data is only recorded when a valid GPS fix is available

- 🎯 **Manual pothole marking**
  - Tap anywhere on screen to mark an event
  - Captures pre-event buffered data

- 🧠 **Continuous baseline capture**
  - Automatically records “normal driving” data
  - Excludes windows near pothole events

- 🚦 **Smart recording control**
  - Start/Stop via header button
  - Stability check ensures device is mounted correctly

- 📤 **Export data**
  - NDJSON file per vehicle (registration-based)
  - Share via iOS share sheet

- 🗑 **Data management**
  - Delete captured data from Settings
  - UI reflects data availability

- 🛠 **Debug mode**
  - Toggle logging on/off in Settings
  - Logging disabled in release builds

---

## 📱 How to Use

### 1. Setup

- Enter:
  - Make
  - Model
  - Registration
- Mount device securely in vehicle

---

### 2. Recording

- Press ▶ to start recording
- Ensure status shows:


---

### 3. Capture Events

- Tap anywhere when you feel a pothole
- App captures:
- Pre-event motion data
- Timestamp
- GPS location
- Vehicle metadata

---

### 4. Stop Recording

- Press ⏸ to pause recording

---

### 5. Export Data

- Press 📤 (Share icon)
- File name: <registration>.ndjson


---

## 📦 Data Format (NDJSON)

Each line is a JSON object:

```json
{
"type": "pothole",
"ts": 1700000000,
"make": "Audi",
"model": "e-tron GT",
"registration": "BD73WZT",
"lat": 51.5074,
"lng": -0.1278,
"samples": [12, -8, 5, ...]
}
```

### Fields

| Field | Description |
|------|------------|
| type | "pothole" or "normal" |
| ts | Unix timestamp |
| make/model/registration | Vehicle metadata |
| lat/lng | GPS coordinates |
| samples | Acceleration data (scaled ×1000) |

---

## 🧠 Signal Processing

- Uses CoreMotion deviceMotion
- Projects acceleration onto gravity vector to isolate vertical movement
- Applies low-pass filtering to reduce noise
- Maintains rolling buffer (~5 seconds)
- Stability detection uses gravity vector variance (not acceleration)

---

## ⚙️ Settings

### Graph
- Time window (0.5s → 4s)
- Y-scale (±0.2g → ±2.0g)

### Debug
- Enable/disable logging

### Data
- Delete captured dataset

---

## 🏗 Architecture Overview

### Core Components

- ContentView.swift  
  Main UI and interaction layer

- MotionTest.swift  
  Motion + GPS processing and data capture

- GraphView.swift  
  Real-time signal visualisation

- UserSettings.swift  
  Persistent configuration

- SettingsView.swift  
  Settings UI

- Log.swift  
  Debug logging (disabled in release)

---

## ⚠️ Important Notes

- Device must be rigidly mounted
- Data is not recorded without GPS fix
- Designed for data collection, not real-time detection (yet)

---

## 🚀 Roadmap

- Adaptive pothole detection (per-vehicle baseline)
- Real-time anomaly detection
- Multi-vehicle calibration
- Cloud ingestion pipeline

---

## 🧪 Development

### Logging

Controlled via:

    Settings → Debug → Enable Debug Logging

Only active in DEBUG builds.

---

## 👤 Author

Mark Tyers

