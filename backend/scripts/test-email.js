// Checks the email settings and sends a test email:   npm run test:email -- someone@example.com
// Prints what is set in .env and the exact error from Gmail when sending fails.
const nodemailer = require('nodemailer');
const config = require('../src/config');

async function main() {
  const to = process.argv[2];
  const { host, port, user, pass, from } = config.smtp;
  console.log(`SMTP_HOST: ${host || '(empty)'}   SMTP_PORT: ${port}`);
  console.log(`SMTP_USER: ${user || '(empty)'}   MAIL_FROM: ${from}`);
  console.log(`SMTP_PASS: ${pass ? `set (${pass.replace(/\s/g, '').length} letters)` : '(empty)'}`);
  if (!host || !user || !pass) {
    console.log('\n✘ Email is in dev mode: codes are printed in the server console, no email is sent.');
    console.log('  Add the Codespaces secret SMTP_PASS (the Gmail app password), then stop and restart the Codespace.');
    process.exitCode = 1;
    return;
  }
  const transporter = nodemailer.createTransport({ host, port, secure: port === 465, auth: { user, pass } });
  try {
    await transporter.verify();
    console.log('\n✔ Gmail accepted the login.');
  } catch (e) {
    console.log(`\n✘ Gmail refused the login: ${e.message}`);
    console.log('  Check that 2-step verification is on for this Gmail account and that SMTP_PASS is an');
    console.log('  app password from https://myaccount.google.com/apppasswords (not the normal password).');
    process.exitCode = 1;
    return;
  }
  if (!to) {
    console.log('Add an address to send a test email: npm run test:email -- someone@example.com');
    return;
  }
  const info = await transporter.sendMail({ from, to, subject: 'Study Spot test email', text: 'This is a test email from Study Spot. Claim codes will arrive like this one.' });
  console.log(`✔ Test email sent to ${to} (${info.response}). If it is not in the inbox, check Spam / Quarantine.`);
}

main().catch((e) => {
  console.error('✘ Sending failed:', e.message);
  process.exitCode = 1;
});
