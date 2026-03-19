import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificacionService {
  static final NotificacionService _instance = NotificacionService._internal();
  factory NotificacionService() => _instance;
  NotificacionService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _inicializada = false;

  Future<void> iniciar() async {
    if (_inicializada) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const config = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(config);
    _inicializada = true;
    print('NotificacionService: Inicializado');
  }

  Future<void> enviar(String titulo, String cuerpo) async {
    if (!_inicializada) await iniciar();
    const android = AndroidNotificationDetails(
      'canal_temperatura',
      'Alertas de Temperatura',
      importance: Importance.high,
    );
    const platform = NotificationDetails(android: android, iOS: DarwinNotificationDetails());
    await _plugin.show(0, titulo, cuerpo, platform);
  }
}