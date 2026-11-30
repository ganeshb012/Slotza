# Slotza — Running on Physical Android Phone & Generating APK

## 1. Prerequisites
- **Node.js 20+** and **Python 3.11+**
- **Android Studio** (includes Android SDK, Gradle, and JDK 17+)
- USB debugging enabled on your Android phone (or an Android Emulator)

## 2. Start the Backend Server (LAN Accessible)
Run FastAPI bound to `0.0.0.0` so your physical phone on the same Wi-Fi network can reach it:

```powershell
cd d:\Slotza\backend
.\.venv\Scripts\uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Find your computer's local Wi-Fi IPv4 address using `ipconfig` (for example `192.168.1.10`).

## 3. Build Frontend & Sync Capacitor Android
```powershell
cd d:\Slotza\frontend
npm run build
npx cap sync android
```

## 4. Open in Android Studio & Run on Phone
```powershell
cd d:\Slotza\frontend
npx cap open android
```
1. Connect your Android phone via USB and accept the **Allow USB debugging** prompt.
2. In Android Studio, select your phone in the device dropdown and click **Run (▶)**.
3. Inside the Slotza app on your phone, open **Settings (gear icon)** → **Backend API URL**, enter `http://<YOUR_PC_IP>:8000`, and tap **Save Server URL** (if using the Android Emulator, `http://10.0.2.2:8000` is used automatically).

## 5. Generate a Debug or Release APK
### Option A — Android Studio UI
- **Build → Build Bundle(s) / APK(s) → Build APK(s)**
- APK output: `d:\Slotza\frontend\android\app\build\outputs\apk\debug\app-debug.apk`

### Option B — Gradle CLI
```powershell
cd d:\Slotza\frontend\android
.\gradlew assembleDebug
```

## 6. Demo Accounts
- **Customer:** `aarav@slotza.demo` / `Demo@123`
- **Parking Owner:** `priya@slotza.demo` / `Demo@123`
