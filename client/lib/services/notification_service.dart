// ignore_for_file: avoid_print

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

class NotificationService extends GetxService {
  FirebaseMessaging? _firebaseMessaging;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  @override
  void onInit() {
    super.onInit();
    _initFirebase();
  }

  Future<void> _initFirebase() async {
    try {
      _firebaseMessaging = FirebaseMessaging.instance;
      _initNotifications();
    } catch (e) {
      print('Firebase not initialized. Push notifications disabled: $e');
    }
  }

  Future<void> _initNotifications() async {
    if (_firebaseMessaging == null) return;

    // Request permission (iOS/Android 13+)
    await _firebaseMessaging!.requestPermission();

    // Get token for registration
    String? token = await _firebaseMessaging!.getToken();
    print('FCM Token: $token');

    // Local notifications initialization
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings();
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Handle notification click
        print('Notification clicked: ${response.payload}');
      },
    );

    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _showLocalNotification(message);
    });
  }

  void _showLocalNotification(RemoteMessage message) {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'call_channel',
          'Incoming Calls',
          channelDescription: 'Channel for incoming call notifications',
          importance: Importance.max,
          priority: Priority.high,
          fullScreenIntent: true,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    _localNotifications.show(
      id: 0,
      title: message.notification?.title ?? 'Incoming Call',
      body: message.notification?.body ?? 'Someone is calling you...',
      notificationDetails: details,
      payload: 'call_data',
    );
  }
}
