import 'dart:js_interop';

@JS('sberPushSubscribe')
external JSPromise<JSString?> _subscribe(JSString publicKey);

@JS('sberPushUnsubscribe')
external JSPromise<JSAny?> _unsubscribe();

Future<String?> subscribeToWebPush(String publicKey) async =>
    (await _subscribe(publicKey.toJS).toDart)?.toDart;

Future<void> unsubscribeFromWebPush() async {
  await _unsubscribe().toDart;
}
