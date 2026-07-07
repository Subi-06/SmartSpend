import 'dart:async';
import 'dart:developer' as dev;
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  final _notificationStreamController = StreamController<NotificationPayload>.broadcast();

  Stream<NotificationPayload> get onNotificationReceived => _notificationStreamController.stream;

  /// Initializes FCM and listens for messages
  Future<void> initialize() async {
    dev.log('Initializing Notification Service...');
    try {
      // Setup Firebase Cloud Messaging stubs/handling
      // In a real device setup, this requires firebase_core options configured
      final FirebaseMessaging messaging = FirebaseMessaging.instance;
      
      // Request permission
      NotificationSettings settings = await messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      
      dev.log('User granted notification permission: ${settings.authorizationStatus}');

      // Get FCM token
      String? token = await messaging.getToken();
      dev.log('FCM Device Token: $token');

      // Listen for foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        dev.log('Received FCM message in foreground: ${message.notification?.title}');
        if (message.notification != null) {
          triggerNotification(
            title: message.notification!.title ?? 'New Message',
            body: message.notification!.body ?? '',
            type: NotificationType.fcm,
          );
        }
      });
    } catch (e) {
      dev.log('Firebase Cloud Messaging init failed (probably due to missing config). Running in local simulation mode. Error: $e');
    }
  }

  /// Manually triggers a local notification (e.g. for budget alerts, goal reminders, or SMS simulator)
  void triggerNotification({
    required String title,
    required String body,
    required NotificationType type,
  }) {
    final payload = NotificationPayload(
      title: title,
      body: body,
      type: type,
      timestamp: DateTime.now(),
    );
    _notificationStreamController.add(payload);
    dev.log('Local Notification Triggered: "$title" - "$body"');
  }

  void dispose() {
    _notificationStreamController.close();
  }
}

enum NotificationType {
  fcm,
  budgetAlert,
  budgetWarning,
  savingsGoal,
  dailyReminder,
  weeklySummary,
  monthlySummary,
}

class NotificationPayload {
  final String title;
  final String body;
  final NotificationType type;
  final DateTime timestamp;

  NotificationPayload({
    required this.title,
    required this.body,
    required this.type,
    required this.timestamp,
  });
}
