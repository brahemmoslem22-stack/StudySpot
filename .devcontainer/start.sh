#!/usr/bin/env bash
# Runs every time you open the Codespace: fills the demo data and starts the server.
cd "$(dirname "$0")/../backend"
WELCOME="$(cd .. && pwd)/.devcontainer/welcome.sh"

# Every new terminal shows the demo accounts and commands (added once)
grep -qs "studyspot-welcome" ~/.bashrc || echo "[ -f \"$WELCOME\" ] && bash \"$WELCOME\" # studyspot-welcome" >> ~/.bashrc

# Email and SMS settings from the Codespaces secrets (see secrets.sh)
bash "$(cd .. && pwd)/.devcontainer/secrets.sh"

URL="https://${CODESPACE_NAME:-localhost}-4000.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"

if curl -fs http://localhost:4000/api/health >/dev/null 2>&1; then
  echo "Study Spot is already running: $URL"
  echo "(If you just added a secret, stop and restart the Codespace so the server uses it.)"
  bash "$WELCOME"
  exit 0
fi

echo "==> Filling the demo data"
npm run seed
npm run seed:demo

# Once the server is up, make port 4000 public so your phone can reach it.
(
  for i in $(seq 1 60); do
    curl -fs http://localhost:4000/api/health >/dev/null 2>&1 && break
    sleep 2
  done
  gh codespace ports visibility 4000:public -c "$CODESPACE_NAME" >/dev/null 2>&1 \
    && echo ">>> Port 4000 is now Public (needed for the phone app)." \
    || echo ">>> Could not make port 4000 Public automatically. Do it by hand in the PORTS tab."
  echo ""
  echo "=================================================================="
  echo " Study Spot is running!"
  echo " Open the app:      $URL"
  echo " Phone app address: $URL"
  echo "=================================================================="
  bash "$WELCOME"
  npm run --silent demo
) &

npm run dev
