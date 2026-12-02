const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

async function main() {
  const [email] = process.argv.slice(2);
  if (!email) throw new Error('Provide the email of an existing local emulator user.');
  process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
  initializeApp({ projectId: 'demo-sbersmile' });
  const auth = getAuth();
  const user = await auth.getUserByEmail(email);
  await auth.setCustomUserClaims(user.uid, { ...user.customClaims, admin: true });
  console.log('Admin access granted in the local emulator. Sign in again.');
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
