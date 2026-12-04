import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';

abstract interface class IPushMessagingClient {
  Future<String?> getToken();

  Future<void> deleteToken();

  Future<bool> requestPermission();

  Stream<RemoteMessage> get onMessage;

  Stream<String> get onTokenRefresh;

  void registerBackgroundHandler({required BackgroundMessageHandler handler});
}

@LazySingleton(as: IPushMessagingClient)
class FirebasePushMessagingClient implements IPushMessagingClient {
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<String?> getToken() => _messaging.getToken();

  @override
  Future<void> deleteToken() => _messaging.deleteToken();

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Stream<RemoteMessage> get onMessage => FirebaseMessaging.onMessage;

  @override
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  void registerBackgroundHandler({required BackgroundMessageHandler handler}) =>
      FirebaseMessaging.onBackgroundMessage(handler);
}
