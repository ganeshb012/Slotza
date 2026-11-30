# Slotza Flutter App — Build & Run Guide

Your existing FastAPI backend (`d:\Slotza\backend`) and React app (`d:\Slotza\frontend`) remain untouched.
This Flutter app (`d:\Slotza\flutter_app`) connects to the exact same FastAPI backend.

## 1. Prerequisites
1. **Flutter SDK** (`flutter doctor` passing)
2. **Java JDK 17+** & **Android SDK** (via Android Studio or Android Command-Line Tools)

## 2. Start the FastAPI Backend
```powershell
cd d:\Slotza\backend
.\.venv\Scripts\uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

## 3. Generate Platform Folders & Install Packages
Since `flutter` was not yet installed when these files were generated, run `flutter create .` inside `d:\Slotza\flutter_app` once to generate any missing Gradle/iOS wrapper files without overwriting `lib/` or `pubspec.yaml`:

```powershell
cd d:\Slotza\flutter_app
flutter create .
flutter pub get
```

## 4. Run on Your Physical Android Phone (USB Debugging)
```powershell
cd d:\Slotza\flutter_app
flutter run
```
- On a **physical phone**, open **Settings (gear icon)** inside Slotza → **Backend API URL**, enter `http://<YOUR_PC_IP>:8000`, and tap **Save Server URL**.
- On an **Android Emulator**, `http://10.0.2.2:8000` is used automatically.

## 5. Build Release / Debug APK
```powershell
cd d:\Slotza\flutter_app
flutter build apk --debug
```
Output APK: `d:\Slotza\flutter_app\build\app\outputs\apk\debug\app-debug.apk`
