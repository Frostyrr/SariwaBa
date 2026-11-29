<img width="1376" height="340" alt="Sariwaba with bg - Copy" src="https://github.com/user-attachments/assets/ca9fc460-8111-4b55-a4e2-b7214ce663c2" />

## SariwaBa? — Tilapia Freshness Classification System

> **SariwaBa?** (_"Is it fresh?"_) is a cross-platform mobile and web decision-support application powered by computer vision and deep learning. Built for household buyers and small-scale fish vendors, it provides preliminary **Fresh** or **Not Fresh** Tilapia screening from smartphone photos of the **eye** or **exposed gill**—backed by automatic whole-fish eye localization and strict input validation.

> **Scope Note:** SariwaBa? is a preliminary visual screening tool for **Tilapia** only. Model confidence scores reflect visual classification certainty and are **not** a species guarantee, remaining shelf-life estimate, or food-safety certification.

---

## System Highlights

- **Three-Model Visual Screening Pipeline:**
  - **Eye Finder (YOLOv8n — Model C):** Automatically locates visible Tilapia eyes in whole-fish and multi-fish tray photos and generates selectable square crop previews (`Detected Eyes` gallery).
  - **Input Suitability Gate (MobileNetV3-Small — Model A):** Screens uploads before classification (`eye`, `gill`, `whole_tilapia`, `unsupported` at a `0.85` confidence threshold) to block non-fish objects, red market trays, blurry uploads, region mismatches, and uncropped whole fish with actionable recovery prompts.
  - **Binary Freshness Classifier (MobileNetV3-Small — Model B):** Classifies verified Tilapia eye and exposed-gill close-ups as **Fresh** or **Not Fresh** (with a `0.55` borderline-uncertainty guard).
- **Flexible Scanning & Cropping:** Supports single-image and sequential batch uploads, `Auto` / `Eye` / `Exposed Gill` inspection modes, interactive eye selection, and a `1:1` manual square cropper.
- **Google Sign-In & Guest Mode:** 1-click Google OAuth 2.0 authentication for persistent PostgreSQL scan history, plus instant Guest mode with local session caching.
- **CSV History Export:** Export scan history directly to CSV on both Web and Android.
- **Runtime API Configuration:** Configure custom backend server URLs directly from the mobile welcome screen for flexible local/LAN demos.
- **Admin Console & Telemetry:** Role-based dashboard featuring live scan analytics, rejection telemetry, system health, user management, and append-only audit logs.

---

## Technology Stack

| Layer | Technologies |
| :--- | :--- |
| **Web & Mobile Frontend** | Flutter, Dart, Riverpod |
| **Authentication** | Google OAuth 2.0 |
| **Backend API** | Django, Django REST Framework (DRF) |
| **Computer Vision & ML** | PyTorch, Torchvision (`MobileNetV3-Small`), Ultralytics (`YOLOv8n`), Pillow / `pillow-heif` |
| **Database & Deployment** | PostgreSQL, Docker, Docker Compose |

---

## How to Run the Project

You can run the backend either using **Docker** (recommended for quick team onboarding) or **manually via Python virtualenv**.

### Option A: Using Docker (Recommended for Teammates)

With Docker Desktop installed, you do not need to install Python, PostgreSQL, or any dependencies manually.

```bash
# 1. Start both PostgreSQL and Django Backend
docker compose up --build

# (Optional) Run in background / detached mode:
docker compose up -d

# Stop containers:
docker compose down
```

> For full Docker commands, administrative tasks, and troubleshooting, refer to [DOCKER_README.md](DOCKER_README.md).

---

### Option B: Running Locally (Manual Setup)

#### 1. Backend (Django + PostgreSQL):

```bash
# Navigate to backend directory
cd backend

# Activate virtual environment (Windows PowerShell)
.\.venv\Scripts\Activate

# Apply database migrations to PostgreSQL
python manage.py migrate

# Run Django development server
python manage.py runserver
```

#### 2. Frontend (Flutter Web & Mobile):

```bash
# Navigate to frontend directory
cd frontend

# Install Flutter dependencies
flutter pub get

# Run on Chrome with standard port
flutter run -d chrome --web-port 7357

# For demonstration
flutter build web
or
flutter build web --wasm
py -m http.server 7357 --bind localhost --directory build/web

# build with google oauth on wireless
flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.9:8000 --dart-define=GOOGLE_WEB_CLIENT_ID=104697469786-jjf8bei38i7c535in3fgc4vppifv8aem.apps.googleusercontent.com
```

Google login on web uses Google's rendered sign-in button on the login page.
Other "Connect Google" actions open that page. Configure the OAuth Web client
in Google Cloud with Authorized JavaScript origins `http://localhost` and
`http://localhost:7357`. If you use a different host or port, authorize that
exact origin as well.

The frontend `GOOGLE_WEB_CLIENT_ID` must match the backend `.env`
`GOOGLE_CLIENT_ID`. To override the frontend default, run:

```bash
flutter run -d chrome --web-port 7357 --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
```

After changing frontend OAuth configuration, restart Flutter or rebuild the
served web files and reload the page. After changing `backend/.env`, recreate
the backend with `docker compose up -d --force-recreate backend`.
