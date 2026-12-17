import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  // Inisialisasi notifikasi
  static Future<void> init() async {
    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const settings = InitializationSettings(
      android: androidSettings,
    );

    await _notifications.initialize(settings);

    // Meminta izin notifikasi Android 13 ke atas
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();
  }

  // Menampilkan notifikasi
  static Future<void> tampilkan({
    required String judul,
    required String pesan,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'kuliner_kita_channel',
        'Notifikasi Kuliner Kita',
        channelDescription: 'Pemberitahuan pesanan Kuliner Kita',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
      ),
    );

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      judul,
      pesan,
      details,
    );
  }
}
