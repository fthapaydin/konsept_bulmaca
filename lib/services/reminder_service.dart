import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Günlük "Günün Bulmacası" hatırlatması.
///
/// Her gün tekrarlayan tek bildirim yerine önümüzdeki [daysAhead] günün her
/// biri ayrı planlanır. Böylece oyuncu bugünkü bulmacayı çözdüyse bugünün
/// bildirimi hiç planlanmaz ("sadece çözmediysen hatırlat"). Uygulama her
/// açılışta ve günlük bulmaca çözülünce plan yenilenir.
abstract class ReminderService {
  /// Bildirim izni ister (Android 13+). İzin verildiyse true döner.
  Future<bool> requestPermission();

  Future<void> reschedule({
    required bool enabled,
    required int hour,
    required int minute,
    required bool todayDailyDone,
  });
}

/// Testler ve desteklenmeyen platformlar için sessiz uygulama.
class NoOpReminderService implements ReminderService {
  const NoOpReminderService();

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> reschedule({
    required bool enabled,
    required int hour,
    required int minute,
    required bool todayDailyDone,
  }) async {}
}

class LocalReminderService implements ReminderService {
  LocalReminderService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int daysAhead = 7;
  static const int _baseId = 4100;
  static const String _channelId = 'daily_reminder';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> _ensureInitialized() async {
    if (_initialized) return true;
    if (!_supported) return false;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Hatırlatma servisi başlatılamadı: $e');
    }
    return _initialized;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> requestPermission() async {
    if (!await _ensureInitialized()) return false;
    try {
      return await _android?.requestNotificationsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> reschedule({
    required bool enabled,
    required int hour,
    required int minute,
    required bool todayDailyDone,
  }) async {
    if (!await _ensureInitialized()) return;
    try {
      for (var i = 0; i < daysAhead; i++) {
        await _plugin.cancel(id: _baseId + i);
      }
      if (!enabled) return;

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Günlük hatırlatma',
          channelDescription:
              'Günün Bulmacası çözülmediyse seçtiğin saatte hatırlatır',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

      final now = tz.TZDateTime.now(tz.local);
      for (var i = 0; i < daysAhead; i++) {
        final day = now.add(Duration(days: i));
        final at = tz.TZDateTime(
          tz.local,
          day.year,
          day.month,
          day.day,
          hour,
          minute,
        );
        if (i == 0 && (todayDailyDone || !at.isAfter(now))) continue;
        final isSunday = at.weekday == DateTime.sunday;
        await _plugin.zonedSchedule(
          id: _baseId + i,
          scheduledDate: at,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: isSunday ? 'Pazar Eki yayında' : 'Günün Bulmacası hazır',
          body: isSunday
              ? 'Haftanın büyük bulmacası 4× bitirme ödüllü. Serini de korumayı unutma!'
              : 'Bugünkü bulmacayı çözüp serini koru.',
        );
      }
    } catch (e) {
      debugPrint('Hatırlatma planlanamadı: $e');
    }
  }
}
