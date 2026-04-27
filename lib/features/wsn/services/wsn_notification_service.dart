import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Service for showing local notifications related to WSN relay activities.
class WsnNotificationService {
  WsnNotificationService._();

  static final FlutterLocalNotificationsPlugin
      _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  static bool _isInitialized = false;

  /// Initialize the notification service.
  /// Call this once in main() before runApp().
  static Future<void> init() async {
    if (_isInitialized) return;

    try {
      // Android-specific initialization
      const AndroidInitializationSettings androidInitSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS-specific initialization (for future iOS support)
      const DarwinInitializationSettings iosInitSettings =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const InitializationSettings initSettings = InitializationSettings(
        android: androidInitSettings,
        iOS: iosInitSettings,
      );

      await _flutterLocalNotificationsPlugin.initialize(initSettings);
      _isInitialized = true;
      debugPrint('[WSN] Notification service initialized');
    } catch (e) {
      debugPrint('[WSN] Notification init error: $e');
    }
  }

  /// Show a notification when this device is relaying a message.
  ///
  /// Parameters:
  /// - [senderId]: Original sender's node ID (for identification)
  /// - [senderName]: Human-readable sender name
  /// - [ttlRemaining]: Time-to-live remaining for the message
  /// - [messageId]: Unique message ID (to avoid duplicates)
  static Future<void> showForwardingNotification({
    required String senderId,
    required String senderName,
    required int ttlRemaining,
    required String messageId,
  }) async {
    if (!_isInitialized) {
      debugPrint('[WSN] Notification service not initialized');
      return;
    }

    try {
      // Sanitize inputs
      final safeSenderId =
          senderId.trim().isEmpty ? 'Unknown' : senderId.trim();
      final safeSenderName =
          senderName.trim().isEmpty ? 'Unknown Node' : senderName.trim();
      final safeMessageId =
          messageId.trim().isEmpty ? 'msg_unknown' : messageId.trim();

      const title = 'WSN Message Relay';
      final body =
          'Forwarding from $safeSenderName [$safeSenderId] (TTL: $ttlRemaining remaining)';

      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        'wsn_relay_channel',
        'WSN Relay Notifications',
        channelDescription: 'Notifications for WSN message relaying',
        importance: Importance.low,
        priority: Priority.low,
        showProgress: false,
        autoCancel: true,
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: false,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Use hash of messageId as notification ID to avoid duplicates
      final notificationId = safeMessageId.hashCode & 0x7FFFFFFF;

      await _flutterLocalNotificationsPlugin.show(
        notificationId,
        title,
        body,
        notificationDetails,
      );

      debugPrint(
        '[WSN] Relay notification shown: id=$safeMessageId, sender=$safeSenderName, ttl=$ttlRemaining',
      );
    } catch (e) {
      debugPrint('[WSN] Error showing relay notification: $e');
      // Don't rethrow - graceful degradation
    }
  }

  /// Show a notification when this device receives a DIRECT message intended for it.
  static Future<void> showDirectMessageNotification({
    required String senderId,
    required String senderName,
    required String messageId,
  }) async {
    if (!_isInitialized) {
      debugPrint('[WSN] Notification service not initialized');
      return;
    }

    try {
      final safeSenderName =
          senderName.trim().isEmpty ? 'Unknown Node' : senderName.trim();
      final safeMessageId =
          messageId.trim().isEmpty ? 'msg_unknown' : messageId.trim();

      const title = 'New Private Message';
      final body = 'Message from $safeSenderName';

      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        'wsn_direct_channel',
        'WSN Direct Message Notifications',
        channelDescription: 'Notifications for direct messages received',
        importance: Importance.high,
        priority: Priority.high,
        showProgress: false,
        autoCancel: true,
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final notificationId = safeMessageId.hashCode & 0x7FFFFFFF;

      await _flutterLocalNotificationsPlugin.show(
        notificationId,
        title,
        body,
        notificationDetails,
      );

      debugPrint(
        '[WSN] Direct message notification shown: id=$safeMessageId, sender=$safeSenderName',
      );
    } catch (e) {
      debugPrint('[WSN] Error showing direct message notification: $e');
    }
  }

  /// Cancel a notification by message ID.
  static Future<void> cancelNotification(String messageId) async {
    if (!_isInitialized) return;

    try {
      final notificationId = messageId.hashCode & 0x7FFFFFFF;
      await _flutterLocalNotificationsPlugin.cancel(notificationId);
    } catch (e) {
      debugPrint('[WSN] Error canceling notification: $e');
    }
  }

  /// Cancel all WSN relay notifications.
  static Future<void> cancelAllNotifications() async {
    if (!_isInitialized) return;

    try {
      await _flutterLocalNotificationsPlugin.cancelAll();
      debugPrint('[WSN] All relay notifications cancelled');
    } catch (e) {
      debugPrint('[WSN] Error canceling all notifications: $e');
    }
  }
}
