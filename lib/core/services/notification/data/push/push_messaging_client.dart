import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';

abstract interface class IPushMessagingClient {
  Future<String?> getToken();

  Future<void> deleteToken();

  Future<bool> requestPermission();

  Stream<RemoteMessage> get onMessage;

  Stream<RemoteMessage> get onMessageOpenedApp;

  Future<RemoteMessage?> getInitialMessage();

  Stream<String> get onTokenRefresh;

  void registerBackgroundHandler({required BackgroundMessageHandler handler});
}

@LazySingleton(as: IPushMessagingClient)
class FirebasePushMessagingClient implements IPushMessagingClient {
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<String?> getToken() =>
      Firebase.apps.isEmpty ? Future<String?>.value() : _messaging.getToken();

  @override
  Future<void> deleteToken() =>
      Firebase.apps.isEmpty ? Future<void>.value() : _messaging.deleteToken();

  @override
  Future<bool> requestPermission() async {
    if (Firebase.apps.isEmpty) {
      return false;
    }
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Stream<RemoteMessage> get onMessage => FirebaseMessaging.onMessage;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp;

  @override
  Future<RemoteMessage?> getInitialMessage() => Firebase.apps.isEmpty
      ? Future<RemoteMessage?>.value()
      : _messaging.getInitialMessage();

  @override
  Stream<String> get onTokenRefresh => Firebase.apps.isEmpty
      ? const Stream<String>.empty()
      : _messaging.onTokenRefresh;

  @override
  void registerBackgroundHandler({required BackgroundMessageHandler handler}) {
    if (Firebase.apps.isEmpty) {
      return;
    }
    FirebaseMessaging.onBackgroundMessage(handler);
  }
}
