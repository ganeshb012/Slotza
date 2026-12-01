# Slotza — AI-Powered Smart Neighborhood Parking Marketplace

Unified mobile & web parking marketplace built with **Flutter (Dart)**, **FastAPI**, **SQLite**, **OpenStreetMap**, and a multilingual (**English / Hindi / Marathi**) voice + text AI assistant (**Slotza AI**). Any user can both book nearby parking spaces and publish/manage their unused parking slots from one account.

## Quick Start with Docker (No Secret Keys Required)

```bash
docker compose up --build
```

- **App URL:** `http://localhost:3000`
- **Backend API:** `http://localhost:8000` (`http://localhost:8000/api/health`)
- **Login OTP (Prototype Mode):** `142536`
- No `.env` file or external API keys are required to start and use the app. See `.env.example` for optional configuration variables.

## Running Tests

```bash
cd backend
.venv\Scripts\python.exe -m pytest tests -q
```
