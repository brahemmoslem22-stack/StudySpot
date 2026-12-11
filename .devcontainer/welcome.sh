#!/usr/bin/env bash
# Shown in every new terminal of the Codespace: the demo accounts and the useful commands.
URL="https://${CODESPACE_NAME:-localhost}-4000.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
cat <<MSG

 Study Spot demo                     app: $URL
 ------------------------------------------------------------------
 Accounts (password: password123)
   student  yasmine@demo.tn          student  moslem.brahem@supcom.tn
   owner    owner@demo.tn            owner    ranim.yahyaoui@supcom.ucar.tn

 Commands (run them in the backend folder: cd backend)
   npm run demo        show what is in the database (accounts, friends, spots, documents)
   npm run seed        demo accounts, groups and real Tunis spots
   npm run seed:demo   Moslem + Yasmine friends, 2 spaces for Ranim to claim, 3 documents
   npm run demo:reset  before a demo: Ranim's 2 spaces show "This is my spot" again
   npm run dev         start the server (it starts on its own when you open the Codespace)
   npm test            run the backend tests
 Show this again: bash .devcontainer/welcome.sh
 ------------------------------------------------------------------

MSG
