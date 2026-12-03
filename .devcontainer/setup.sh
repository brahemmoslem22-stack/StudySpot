#!/usr/bin/env bash
# Runs ONCE, when the Codespace is created. Installs everything (takes ~5-10 minutes).
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"

echo "==> 1/4 Backend: installing Node packages"
cd "$ROOT/backend"
npm ci
if [ ! -f .env ]; then
  cp .env.example .env
  sed -i "s#^MONGODB_URI=.*#MONGODB_URI=mongodb://mongo:27017/studyspot#" .env
  sed -i "s#^JWT_SECRET=.*#JWT_SECRET=$(node -e "console.log(require('crypto').randomBytes(32).toString('hex'))")#" .env
  echo "WEB_DIR=../studyspot_app/build/web" >> .env
fi

echo "==> 2/4 Installing Flutter (stable)"
if [ ! -x "$HOME/flutter/bin/flutter" ]; then
  git clone --depth 1 -b stable https://github.com/flutter/flutter.git "$HOME/flutter"
fi
export PATH="$HOME/flutter/bin:$PATH"
flutter config --no-analytics >/dev/null
flutter --version

echo "==> 3/4 Adding web support to the Flutter app"
cd "$ROOT/studyspot_app"
if [ ! -d web ]; then
  rm -rf /tmp/webtemplate
  flutter create --platforms=web --project-name studyspot_app /tmp/webtemplate >/dev/null
  cp -r /tmp/webtemplate/web ./web
  sed -i 's#<title>.*</title>#<title>Study Spot</title>#' web/index.html
fi

echo "==> 4/4 Building the web version of the app"
flutter pub get
flutter build web --release

echo "==> Setup finished."
