import 'package:flutter/foundation.dart';

const _goApiOverride = String.fromEnvironment('GO_API_BASE_URL');

String get goApiBaseUrl {
  if (const bool.hasEnvironment('GO_API_BASE_URL')) return _goApiOverride;
  final useDefaultAndroidGo =
      kDebugMode &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      !const bool.hasEnvironment('API_BASE_URL') &&
      !const bool.hasEnvironment('FIREBASE_PROJECT_ID');
  return useDefaultAndroidGo
      ? 'https://sbersmile-panpun.msk1.amvera.tech/api/v1/game'
      : '';
}

Uri goApiUri() {
  final uri = Uri.base.resolve(goApiBaseUrl);
  const localHosts = {'localhost', '127.0.0.1', '::1', '10.0.2.2'};
  if (uri.scheme != 'https' &&
      !(kDebugMode && uri.scheme == 'http' && localHosts.contains(uri.host))) {
    throw StateError('Go credentials require HTTPS outside local debugging');
  }
  return uri;
}
