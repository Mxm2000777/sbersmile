import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'go_game.dart';

const _apiOverride = String.fromEnvironment('API_BASE_URL');
const _projectOverride = String.fromEnvironment('FIREBASE_PROJECT_ID');

// Public Android SDK configuration for the SberSmile Firebase project.
const _androidFirebase = FirebaseOptions(
  projectId: 'sbersmile',
  appId: '1:67675303998:android:c51eeb277b50b8a779e16f',
  apiKey: 'AIzaSyC0FNaABDOCeZaGKASKU8XWt8vcre4mv74',
  messagingSenderId: '67675303998',
);

bool get usesDefaultAndroidFirebase =>
    kDebugMode &&
    !kIsWeb &&
    defaultTargetPlatform == TargetPlatform.android &&
    goApiBaseUrl.isEmpty &&
    !const bool.hasEnvironment('API_BASE_URL') &&
    !const bool.hasEnvironment('FIREBASE_PROJECT_ID');

String get gameApiBaseUrl => usesDefaultAndroidFirebase
    ? 'http://10.0.2.2:5002/sbersmile/us-central1/api/api/v1'
    : _apiOverride;

bool get usesFirebaseGame =>
    usesDefaultAndroidFirebase ||
    (_apiOverride.isNotEmpty && _projectOverride.isNotEmpty);

Future<FirebaseAuth> initializeGameAuth() async {
  if (usesDefaultAndroidFirebase) {
    await Firebase.initializeApp(options: _androidFirebase);
    return FirebaseAuth.instance;
  }

  const projectId = _projectOverride;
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
