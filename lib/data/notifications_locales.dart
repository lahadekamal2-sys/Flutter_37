import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/repositories.dart';

/// Notifications locales réelles (Android et iOS).
class NotificationsLocales implements ServiceNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _initialisation;

  @override
  bool get disponible =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'rappels_seances',
      'Rappels de séance',
      channelDescription: 'Rappels et changements de salle',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _initialiser() => _initialisation ??= _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> demanderPermission() async {
    if (!disponible) return false;
    await _initialiser();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _android;
      if (android == null) return false;
      final granted = await android.requestNotificationsPermission();
      return granted ?? await android.areNotificationsEnabled() ?? false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  @override
  Future<void> afficher({
    required int id,
    required String titre,
    required String texte,
  }) async {
    if (!disponible) return;
    await _initialiser();
    await _plugin.show(
      id: id,
      title: titre,
      body: texte,
      notificationDetails: _details,
    );
  }

  @override
  Future<void> programmer({
    required int id,
    required String titre,
    required String texte,
    required DateTime quand,
  }) async {
    if (!disponible) return;
    await _initialiser();
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      id: id,
      title: titre,
      body: texte,
      // [quand] est une heure locale du téléphone. On transmet l'instant
      // exact en UTC : pas besoin de connaître le nom du fuseau.
      scheduledDate: tz.TZDateTime.from(quand.toUtc(), tz.UTC),
      notificationDetails: _details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> annuler(int id) async {
    if (!disponible) return;
    await _initialiser();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> annulerTout() async {
    if (!disponible) return;
    await _initialiser();
    await _plugin.cancelAll();
  }
}
