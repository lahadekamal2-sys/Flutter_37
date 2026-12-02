
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  Future<void> initialize() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings();

    const settings = InitializationSettings(
      android: android,
      iOS: darwin,
    );

    await _plugin.initialize(settings: settings);
  }

  Future<void> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.requestNotificationsPermission();

    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();

    await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> showRoomChanged({
    required int notificationId,
    required String courseTitle,
    required String oldRoom,
    required String newRoom,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'room_changes',
        'Changements de salle',
        channelDescription: 'Notifications lorsque la salle d’un cours change',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      id: notificationId,
      title: 'Changement de salle',
      body: '$courseTitle : $oldRoom → $newRoom',
      notificationDetails: details,
    );
  }
}
