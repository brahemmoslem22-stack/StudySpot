# Study Spot

A mobile app for Tunisian students:

1. **Spots**: find a place to study (coworking spaces, cafés, libraries), on a list or a map.
2. **Groups**: find or create a study group, with filters and a match score, then chat with it.
3. **Materials**: find and share documents for national exams (Concours ingénieurs / prépa, medicine & pharmacy, Bac, lycées and collèges pilotes).

There are two account types:

- **Students** use spots, groups, friends, chat and materials.
- **Coworking owners** claim the spots that were found by scraping, add missing ones, and keep them up to date (open or closed, free seats, prices, hours and so on).

Guests can look around without an account.

```
studyspot/
├── backend/        Node.js 22 + Express 5 + MongoDB (Mongoose)
└── studyspot_app/  Flutter app (Android + iOS)
```

---

## 0. Run everything on GitHub (nothing to install)

You only need a browser and a GitHub account.

### See the app in your browser (GitHub Codespaces)

1. On the repository page, click the green **Code** button, open the **Codespaces** tab, and click **Create codespace on main**.
2. Wait. The first time takes about 10 minutes: it installs Node.js, MongoDB and Flutter and builds the app. You can watch the progress in the terminal at the bottom.
3. When the terminal says **Study Spot is running!**, a new browser tab opens with the app. If it doesn't, open the **PORTS** tab and click the globe icon next to port 4000.
4. Log in with `yasmine@demo.tn` / `password123`.

Every time the codespace opens, it fills the demo data (`npm run seed` and `npm run seed:demo`), starts the server and prints what is in the database. Every new terminal shows the demo accounts and these commands (run them in `backend/`):

| Command | What it does |
| --- | --- |
| `npm run demo` | Shows what is in the database: accounts, friends, owners and their spots, groups, documents |
| `npm run seed` | Demo accounts, study groups and the real Tunis spots |
| `npm run seed:demo` | Moslem and Yasmine as friends, two coworking spaces Ranim can claim, 3 documents |
| `npm run demo:reset` | Before a demo: Ranim's two coworking spaces lose their owner, so **This is my spot** shows again |
| `npm run dev` | Starts the server (already started when the codespace opens) |
| `npm test` | Runs the backend tests |

Demo accounts, all with the password `password123`: students `yasmine@demo.tn` and `moslem.brahem@supcom.tn`, owners `owner@demo.tn` and `ranim.yahyaoui@supcom.ucar.tn`. To see the list again: `bash .devcontainer/welcome.sh`.

### Always-on server for the APK (free, no Codespace)

The APK needs a server that is always reachable. `render.yaml` deploys the API for free on Render, with the database on MongoDB Atlas:

1. **Database**: on https://www.mongodb.com/cloud/atlas create a free cluster, a database user, and in *Network Access* allow `0.0.0.0/0`. Copy the connection string (`mongodb+srv://...`) and add `/studyspot` before the `?`.
2. **Server**: on https://render.com, *New > Blueprint*, pick this repository. Paste the connection string in `MONGODB_URI` and the Gmail app password in `SMTP_PASS`. The API is then at `https://studyspot-api.onrender.com` (or the name Render gives).
3. **APK**: *Actions > Build Android app > Run workflow* with that address. The new APK works without any Codespace.

On the free plan the server sleeps after 15 minutes without requests and takes about a minute to wake up: open `https://<your address>/api/health` once before a demo. Files uploaded by users are lost when it sleeps (the 3 demo documents are put back on every start).

### Always-on server on Azure (no sleep)

With Azure for Students (school email, no credit card), the API runs on Azure App Service with **Always On**, so the APK answers at once at any time and uploaded files are kept.

1. **Database**: MongoDB Atlas free cluster, as above (`MONGODB_URI`).
2. **Web App**: in the Azure portal, *Create > Web App*: Publish *Code*, Runtime *Node 22 LTS*, OS *Linux*, pricing plan *Basic B1*.
3. **Settings** of the Web App:
   - *Environment variables*: `MONGODB_URI`, `JWT_SECRET` (a random text of 32+ characters), `SMTP_PASS`, `NODE_ENV` = `production`, `UPLOAD_DIR` = `/home/uploads`, `SCM_DO_BUILD_DURING_DEPLOYMENT` = `false`.
   - *Configuration > General settings*: Startup command `npm run seed && npm run seed:demo && npm start`, and **Always On** = On.
4. **GitHub**: download the Web App's *publish profile*, then in this repository *Settings > Secrets and variables > Actions* add the secret `AZURE_WEBAPP_PUBLISH_PROFILE` (the file's content) and the variable `AZURE_WEBAPP_NAME` (the Web App's name).
5. *Actions > Deploy API to Azure > Run workflow*. Check `https://<name>.azurewebsites.net/api/health`.
6. *Actions > Build Android app > Run workflow* with `https://<name>.azurewebsites.net`.

### Real emails for the claim codes (optional)

Without any setting, the claim code ("This is my spot") is printed in the Codespace terminal on a `[dev mode]` line: copy it into the app. To send real codes, add these secrets at https://github.com/settings/codespaces (pick this repository), then restart the Codespace. `.devcontainer/secrets.sh` copies them into `backend/.env`, which never goes to GitHub.

| Secret | For | Value |
|---|---|---|
| `SMTP_PASS` | email | the 16-letter [app password](https://myaccount.google.com/apppasswords) of `studyspot29@gmail.com`, the account that sends the codes (2-step verification must be on) |
| `SMTP_USER` | email | only to send from another Gmail address |

Claim codes are only sent by email. When the Codespace opens, the terminal says if codes go by real email or are printed. Email not arriving? Run `npm run test:email -- your@address` in `backend/`: it shows the settings, the exact error from Gmail, and sends a test email.

Next time, open it from https://github.com/codespaces. It starts in about a minute. A codespace stops on its own after 30 minutes without use. GitHub gives free accounts a monthly allowance (about 60 hours on the default machine).

In the web version, downloads (documents, chat files) go to your browser's Downloads folder. Uploading files uses phone features, so use the phone app for uploads. Everything else works.

### Get the app on your Android phone

The phone app needs the server, so start your codespace first (see above) and keep it open.

1. In the codespace, copy the address printed after **Phone app address** (it ends with `-4000.app.github.dev`). In the **PORTS** tab, port 4000 must say **Public**. If it says Private, right-click it and choose **Port Visibility > Public**.
2. On the repository page, click **Actions**, then **Build Android app** on the left, then **Run workflow**. Paste the address and click the green **Run workflow** button.
3. Wait about 10 minutes, until the run has a green tick.
4. On your phone, sign in to github.com in the browser, open the repository, tap **Releases**, then **studyspot.apk**. Open the downloaded file and allow "install unknown apps" when Android asks.

The address stays the same as long as you keep the same codespace. If you delete it and create a new one, run step 2 again with the new address.

---

## 1. Run the backend

You need **Node.js 22+** and **MongoDB** (install MongoDB Community, or use a free MongoDB Atlas cluster).

```bash
cd backend
npm install
cp .env.example .env      # then open .env and fill it in (see below)
npm run seed              # optional: demo accounts and groups, plus real Tunis coworking spaces, cafés and libraries
npm run seed:demo         # optional: extra demo data (friends, owner with coworking spaces, documents)
npm run dev               # starts on http://localhost:4000 and restarts when you edit src/
```

The demo accounts all use the password `password123`:

- Student: `yasmine@demo.tn`
- Owner: `owner@demo.tn`

`npm run seed:demo` adds, with the same password:

- Student: `moslem.brahem@supcom.tn`, friend of `yasmine@demo.tn`
- Owner: `ranim.yahyaoui@supcom.ucar.tn` (phone 53 090 039), and two coworking spaces in Ariana listed with her email and the demo phone 70 000 039. They have no owner yet: log in as Ranim, open one, tap **This is my spot** and enter the code sent to her email (printed in the server console when SMTP is not set)
- Three approved documents (maths course, physics past paper, computer science TD)

### What to put in `.env`

| Setting | Needed? | What it does |
|---|---|---|
| `MONGODB_URI` | yes | Your MongoDB address |
| `JWT_SECRET` | yes | Any long random text |
| `SMTP_*` | for real claim codes | Sends the 6-digit claim codes by email. A Gmail account with an [app password](https://myaccount.google.com/apppasswords) works for free. Without it, codes are printed in the server console, which is fine for testing. |
| `ANTHROPIC_API_KEY` | optional | Turns on the AI document check (see "Choices"). Without it, the free checker is used. |
| `AI_MODEL` | optional | `claude-opus-5-5` by default. Set `claude-haiku-5-5` to pay less. |

### Useful commands

```bash
npm test                     # 17 automated tests (the API tests need MongoDB running)
npm run scrape:spots         # scrape coworking spaces, cafés and libraries now
npm run scrape:references    # collect reference texts for the free document checker
```

The server scrapes on its own:

- on the first start, when the database is empty;
- then every 3 months (1 January, April, July and October at 3 AM Tunis time).

Scraping runs in the background, so the API works while it runs. Each website has its own limits (40 pages, 8 minutes). A website that is down is skipped after 3 failed tries. Dead links on a website are counted, not printed one by one. If you prefer nodemon to `npm run dev`, `nodemon.json` already makes it ignore `node_modules` and `uploads`.

## 2. Run the app

You need the **Flutter SDK** (3.50 or newer) and Android Studio (for the Android emulator) or Xcode (for iOS).

```bash
cd studyspot_app
flutter pub get
flutter run                                                     # Android emulator
flutter run --dart-define=API_BASE_URL=http://localhost:4000    # iOS simulator
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4000 # real phone: use your PC's Wi-Fi IP
```

The phone and the computer must be on the same Wi-Fi.

To build an Android file you can install, run `flutter build apk --release`. The file is at `build/app/outputs/flutter-apk/app-release.apk`.

---

## 3. Choices I made (and why)

### Chat: simple REST and polling, no Socket.IO
Messages are saved with a normal `POST`. While a chat is open, the app asks `GET /messages?after=<last id>` every 3 seconds. This is the easiest approach to understand and debug. The cost is a delay of up to 3 seconds, which is fine for study chat.

- **Group chat:** every group gets one automatically.
- **Friend chat:** works only between friends. Students have a **Friends** tab: send or accept requests, and tap a friend to chat. Tapping a member in a group (or a name in a group chat) opens their profile with **Add friend**.
- **Files and images:** both can be sent (up to 10 MB).
- **WhatsApp:** a group admin can also add a WhatsApp group link, which only members can see.

### Accounts: 18+ only, and anyone can delete their account
- **Age:** the birth date is required for students and owners at sign-up. Anyone under 18 gets "You must be 18 or older" (checked in the app and on the server, also when editing the profile).
- **Delete my account** (Profile, asks for the password): groups the user created are deleted with their chat, they leave other groups, friendships and private chats are removed, their documents are deleted, and their old group messages show as "Deleted user". An owner's spots stay in the app without an owner.
- **Group admin** can delete the group, and an **uploader** can delete their own document (both ask for confirmation).

### Spots: scraping only, no RNE
- **Sources:**
  - **OpenStreetMap** (Overpass API) for coworking spaces, cafés and libraries in Tunisia. It is free and its licence (ODbL) allows reuse if you credit it. The map shows "© OpenStreetMap contributors".
  - **workin.space**, Tunisia pages, for coworking details such as prices, amenities and photos.
  - **The spot's own website**, read for an email or phone number when the other sources have none.
  - **Nominatim** turns addresses into map positions, at 1 request per second as its rules require.
- **Not scraped:** Google Maps, Facebook and Instagram, because their terms forbid it and they block scrapers.
- **Polite scraping:** the scraper reads `robots.txt`, waits between requests and identifies itself.
- **Every 3 months:** the scrape runs again. Anything the owner edited is kept, because the owner's data wins.
- **Claiming a spot:** the owner presses "Claim". A 6-digit code is sent to the email or phone that was scraped for that spot. Entering the code makes them the owner. A code is sent only when someone asks for it, so no unsolicited messages are sent.
- **Hidden spots:** spots with no email or phone can't be claimed, so they are not shown. A spot can only have one owner, so it can't be claimed twice.
- **Owners can add spots** that scraping missed, and one owner can manage several spots.
- **Availability:** Auto (from opening hours), Open or Closed, plus the number of free seats.

### Document checking
Every upload (PDF, JPEG or PNG, up to 25 MB) is checked before anyone can see it. The checks run in this order:

1. **The file must really be a PDF or image.** The bytes are checked, not just the file name.
2. **Text is read from it.** If the PDF is a scan or the file is a photo, OCR with **tesseract.js** reads it in French, English and Arabic. OCR is free and runs on your server.
3. **Basic checks:** not a duplicate, no offensive words, no "all rights reserved" or copyright notices, and past papers must contain their session year.
4. **The content must match the category chosen** (exam, track, subject, type). This can be done in two ways:
   - **With an Anthropic API key:** Claude reads the text and answers "matches or not" with a confidence. Anything unclear is rejected, as you asked. **This costs money:** usually a few cents per document with Opus, and less with `AI_MODEL=claude-haiku-5-5`. You said you have no AI budget, so it is **off unless you add a key**.
   - **Without a key (free fallback):** the free checker compares the text with keywords for each subject and exam. It also uses reference texts scraped from official and public exam sites (concours-ingenieurs.rnu.tn, the medicine and pharmacy faculty sites, bacweb.tn, devoir.tn, reviserbac.tn). It is decent at "is this maths or chemistry?" and "is this an exam?". It is weak at telling, for example, a Prépa MP maths paper from a Bac maths paper. When unsure it rejects, so some good documents will be rejected.

The uploader sees the result and the reason in "My uploads".

### Other choices
- The design screenshots you sent were followed (colours, cards, pills, the screens for request sent, my groups, join requests and create group).
- **Roles are fixed** at sign-up. Owners only see owner screens.
- **Accepting into a full group** is refused automatically, with "Group is full. Try similar groups."
- **The match score** is out of 100: speciality 40, level 25, age 15, city or online 10, free places 10.
- **The old OCR/RNE owner verification was removed**, as you asked.

### What I could not test here
- **Live scraping:** my sandbox blocks the sites. The parsers were tested on saved copies of the pages, so run `npm run scrape:spots` once yourself.
- **The AI check:** this needs your API key.
- **The app on a phone:** there is no Android SDK here. The code passes `flutter analyze` with no issues and its unit tests pass.

---

## 4. GitHub (optional, but recommended)

GitHub keeps a copy of your code online, with the history of every change. If your computer breaks, nothing is lost, and you can show the project to others.

1. Create an account at https://github.com and click **New repository**. Name it `studyspot`, choose **Private**, and don't add a README.
2. In this folder, run:
   ```bash
   git init
   git add .
   git commit -m "Study Spot first version"
   git branch -M main
   git remote add origin https://github.com/YOUR-USERNAME/studyspot.git
   git push -u origin main
   ```
3. The `.gitignore` file already keeps your `.env` (passwords and keys), `node_modules` and build files out of GitHub. Never remove `.env` from it.

