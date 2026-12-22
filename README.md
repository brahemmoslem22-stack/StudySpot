# StudySpot

**StudySpot** is a mobile app for students in Tunisia. It brings together, in one app, three things students need when revising: finding a place to study, revising in a group, and finding reliable exam documents.

Mobile Project, SUP'COM, supervised by Mme Maroua Nouioua.

---

## 1. The project and its main features

### Two account types

- **Student**: looks for places, joins groups, chats and shares documents.
- **Owner** (manager of a coworking space, café or library): claims and manages their places.
- A **guest** can browse places and documents without an account.

### Features

| Area | What the app does |
|---|---|
| **Study spots** | List and map (OpenStreetMap), "open now" and "free seats" filters, sorting by distance, opening hours, prices, contacts. Real places in Tunis, completed by automatic collection from OpenStreetMap. |
| **Study groups** | Create a group, get suggestions ranked by a match score out of 100 (speciality, level, age, city, free places), send a join request, accept or refuse requests while respecting the group's capacity. |
| **Friends and chat** | Friend requests, a group chat created automatically, private chat between friends, sending files and images. |
| **Exam documents** | Catalogue of national exams (engineering entrance exams, medicine and pharmacy, Bac…), upload of a PDF or image, automatic check before publication (real file type, text reading with OCR, duplicates, copyright, match with the subject and exam), download. |
| **Owner area** | Claim a place with a 6-digit code sent by email ("This is my spot"), add a missing place, update its status (open, closed), free seats, opening hours and prices. |
| **Account** | Sign-up for ages 18 and over, secure login (hashed passwords, JWT token), profile editing, account deletion. |

### Technologies

| Part | Technologies |
|---|---|
| Frontend | Flutter / Dart (Android, iOS, web), flutter_map + OpenStreetMap, geolocator, flutter_secure_storage |
| Backend | Node.js 22, Express 5, JWT, bcrypt, Multer, pdf-parse, Tesseract (OCR), Nodemailer |
| Database | MongoDB 7 with Mongoose (11 collections) |
| Tools | GitHub, GitHub Codespaces, GitHub Actions (APK), Render (online server) |

### Repository layout

```
StudySpot/
├── backend/          REST API: Node.js + Express + MongoDB
│   ├── src/          routes, middlewares, controllers, models, services
│   ├── scripts/      demo data, place collection
│   └── tests/        unit tests and API tests
├── studyspot_app/    Flutter app
│   ├── lib/          screens, API access, session
│   └── test/         Flutter tests
├── .devcontainer/    GitHub Codespaces setup
└── .github/          GitHub Actions workflows (APK, online server)
```

### Demo accounts

All accounts use the password **`password123`**.

| Role | Email |
|---|---|
| Student | `yasmine@demo.tn` |
| Student | `moslem.brahem@supcom.tn` |
| Owner | `owner@demo.tn` |
| Owner | `ranim.yahyaoui@supcom.ucar.tn` |

---

## 2. Quickest start: GitHub Codespaces (nothing to install)

You only need a browser and a GitHub account.

1. On the repository page, click **Code** > **Codespaces** tab > **Create codespace on main**.
2. Wait for the setup to finish (about 10 minutes the first time): Node.js, MongoDB and Flutter are installed, the database is filled and the app is built.
3. When the terminal shows **Study Spot is running!**, the app opens in a new tab. If it doesn't: **PORTS** tab, globe icon next to port **4000**.
4. Log in with `yasmine@demo.tn` / `password123`.

---

## 3. Installing and running the backend

### Requirements

- **Node.js 22** or newer
- **MongoDB 7**: installed on the computer (MongoDB Community) or a free MongoDB Atlas cluster

### Steps

```bash
# 1. Go to the backend folder
cd backend

# 2. Install the dependencies
npm install

# 3. Create the settings file from the template
cp .env.example .env          # on Windows: copy .env.example .env

# 4. Fill the database with the demo data
npm run seed                  # accounts, groups and real places in Tunis
npm run seed:demo             # friends, places to claim and 3 documents

# 5. Start the server
npm run dev                   # http://localhost:4000
```

Check that the server answers:

```bash
curl http://localhost:4000/api/health
# Expected answer: {"ok":true}
```

### The `.env` file

| Variable | Required | What it does |
|---|---|---|
| `PORT` | no (4000 by default) | Server port |
| `MONGODB_URI` | **yes** | MongoDB address, for example `mongodb://127.0.0.1:27017/studyspot` |
| `JWT_SECRET` | **yes** | Random text of at least 32 characters, used to sign login tokens |
| `SMTP_PASS` | no | Gmail app password, to send claim codes by email |
| `ANTHROPIC_API_KEY` | no | Turns on the AI document check (otherwise the free check is used) |

> **Without `SMTP_PASS`**, no email is sent: the 6-digit claim code is printed directly in the server terminal, on a `[dev mode]` line. This is enough for testing.

### Useful commands

| Command | What it does |
|---|---|
| `npm run dev` | Starts the server and restarts it when the code changes |
| `npm start` | Starts the server (production) |
| `npm test` | Runs the 20 backend tests (14 unit, 6 API; MongoDB must be running) |
| `npm run demo` | Shows what is in the database: accounts, friends, places, groups, documents |
| `npm run demo:reset` | Makes the demo places free again (the "This is my spot" button shows again) |
| `npm run scrape:spots` | Runs the collection of places from OpenStreetMap |

---

## 4. Installing and running the frontend

### Requirements

- **Flutter SDK** (Dart 3.14 or newer), check with `flutter doctor`
- Depending on the target: **Android Studio** (Android emulator), **Xcode** (iOS simulator, on Mac) or **Google Chrome** (web version)
- The **backend running** (see part 3)

### Steps

```bash
# 1. Go to the app folder
cd studyspot_app

# 2. Install the dependencies
flutter pub get

# 3. Run the app (pick your target)
flutter run                                                      # Android emulator
flutter run --dart-define=API_BASE_URL=http://localhost:4000     # iOS simulator
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:4000   # browser
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4000  # real phone
```

### Server address

The app reads the API address from `API_BASE_URL`:

| Target | Address to use |
|---|---|
| Android emulator | nothing to set (`http://10.0.2.2:4000` by default, which is the computer seen from the emulator) |
| iOS simulator | `http://localhost:4000` |
| Browser | `http://localhost:4000` |
| Real phone | `http://<computer's Wi-Fi IP address>:4000`; the phone and the computer must be on the same Wi-Fi |

### Building the Android APK

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://<server-address>
```

The file is created in `build/app/outputs/flutter-apk/app-release.apk`.

The APK can also be built without installing anything: on GitHub, **Actions** > **Build Android app** > **Run workflow**, giving the server address. The APK is then published in the repository's **Releases**.

### Tests

```bash
flutter test      # 5 Flutter tests
```

---

## 5. Online version (provided APK)

The provided APK is connected to a server hosted for free on **Render**, with the database on **MongoDB Atlas**; it works without running anything.

- On the free plan, the server goes to sleep after a period without activity. A GitHub Actions task calls it every 10 minutes to keep it awake. If it is asleep anyway, the first request can take up to a minute, then the app answers normally.
- With the APK, the claim code for a place is sent to the place's real email address. To test claiming yourself, run the project locally or in Codespaces: the code is then printed in the server terminal.
- The `render.yaml` file can deploy this server again (set `MONGODB_URI` and `SMTP_PASS` on Render).
