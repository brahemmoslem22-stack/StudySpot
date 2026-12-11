#!/usr/bin/env bash
# Copies the email and SMS settings from your GitHub Codespaces secrets into backend/.env.
# Runs every time the Codespace opens (from start.sh), so a secret added later is used
# after the Codespace restarts. Secrets are never written to GitHub: .env is in .gitignore.
#
# Add the secrets at https://github.com/settings/codespaces (choose this repository):
#   Email (Gmail):  SMTP_PASS = the 16-letter app password of studyspot29@gmail.com
#                   (SMTP_USER only if you send from another Gmail address)
#   SMS (free):     ANDROID_SMS_USER, ANDROID_SMS_PASS from the "SMS Gateway for Android" app
#   SMS (Twilio):   TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_FROM_NUMBER (optional, paid)
# Optional: SMTP_HOST (default smtp.gmail.com), SMTP_PORT (default 465), MAIL_FROM.
cd "$(dirname "$0")/../backend"
[ -f .env ] || cp .env.example .env

# Sets KEY=VALUE in .env, replacing the line if it is there, adding it if not.
set_env() {
  local key="$1" value="$2"
  local escaped
  escaped=$(printf '%s' "$value" | sed -e 's/[\/&|]/\\&/g')
  if grep -q "^${key}=" .env; then
    sed -i "s|^${key}=.*|${key}=${escaped}|" .env
  else
    printf '%s=%s\n' "$key" "$value" >> .env
  fi
}

# Google shows app passwords in groups of 4 letters: the spaces are not part of the password.
[ -n "${SMTP_PASS:-}" ] && SMTP_PASS="${SMTP_PASS// /}"

for key in SMTP_HOST SMTP_PORT SMTP_USER SMTP_PASS MAIL_FROM ANDROID_SMS_USER ANDROID_SMS_PASS TWILIO_ACCOUNT_SID TWILIO_AUTH_TOKEN TWILIO_FROM_NUMBER; do
  [ -n "${!key:-}" ] && set_env "$key" "${!key}"
done

# Gmail only sends from the account itself, so use it as the sender when MAIL_FROM is not given.
if [ -n "${SMTP_USER:-}" ] && [ -z "${MAIL_FROM:-}" ]; then
  set_env MAIL_FROM "Study Spot <${SMTP_USER}>"
fi
grep -q "^SMTP_HOST=." .env || set_env SMTP_HOST smtp.gmail.com
# Codes are sent from the Study Spot account unless another address was given
if ! grep -q "^SMTP_USER=." .env; then
  set_env SMTP_USER studyspot29@gmail.com
  set_env MAIL_FROM "Study Spot <studyspot29@gmail.com>"
fi

value_of() { grep "^$1=" .env | head -1 | cut -d= -f2-; }
echo "==> Claim codes"
if [ -n "$(value_of SMTP_USER)" ] && [ -n "$(value_of SMTP_PASS)" ]; then
  echo "    Email: real emails, sent from $(value_of SMTP_USER)"
else
  echo "    Email: no SMTP secrets, codes are printed in this terminal ([dev mode] lines)"
fi
if [ -n "$(value_of ANDROID_SMS_USER)" ] && [ -n "$(value_of ANDROID_SMS_PASS)" ]; then
  echo "    SMS:   real SMS, sent by your Android phone (SMS Gateway for Android)"
elif [ -n "$(value_of TWILIO_ACCOUNT_SID)" ] && [ -n "$(value_of TWILIO_AUTH_TOKEN)" ] && [ -n "$(value_of TWILIO_FROM_NUMBER)" ]; then
  echo "    SMS:   real SMS with Twilio, from $(value_of TWILIO_FROM_NUMBER)"
else
  echo "    SMS:   no SMS secrets, codes are printed in this terminal ([dev mode] lines)"
fi
