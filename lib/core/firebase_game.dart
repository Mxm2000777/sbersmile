import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

const gameApiBaseUrl = String.fromEnvironment('API_BASE_URL');
const gameFirebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

bool get usesFirebaseGame =>
    gameApiBaseUrl.isNotEmpty && gameFirebaseProjectId.isNotEmpty;

Future<FirebaseAuth> initializeGameAuth() async {
  const projectId = gameFirebaseProjectId;
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const emulatorHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
  const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');

  if (projectId.isEmpty ||
      appId.isEmpty ||
      apiKey.isEmpty ||
      senderId.isEmpty) {
    throw StateError('Firebase configuration is missing');
  }
  if (emulatorHost.isNotEmpty && !projectId.startsWith('demo-')) {
    throw StateError('Use a demo project for local Firebase emulators');
  }

  await Firebase.initializeApp(
    options: FirebaseOptions(
      projectId: projectId,
      appId: appId,
      apiKey: apiKey,
      messagingSenderId: senderId,
      authDomain: '$projectId.firebaseapp.com',
    ),
  );
  final auth = FirebaseAuth.instance;
  if (emulatorHost.isNotEmpty) {
    await auth.useAuthEmulator(emulatorHost, 9099);
  }
  return auth;
}

class FirebaseGuestSession {
  Future<FirebaseAuth>? _auth;
  Future<User>? _signingIn;

  Future<String?> token() async {
    final auth = await (_auth ??= initializeGameAuth());
    final user = auth.currentUser ?? await (_signingIn ??= _signIn(auth));
    return user.getIdToken();
  }

  Future<User> _signIn(FirebaseAuth auth) async {
    try {
      return (await auth.signInAnonymously()).user!;
    } finally {
      _signingIn = null;
    }
  }
}
