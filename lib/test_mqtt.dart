import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

void main() async {
  print('🔌 Probando conexión MQTT a Adafruit IO desde Flutter...');
  print('========================================');

  // Configuración
  const String username = "clp7432";
  const String key = "aio_DxFf54gUIcOJt490ot661Fn5xJFz";
  const String server = "io.adafruit.com";
  const int port = 1883;

  print('📋 Datos de conexión:');
  print('   Usuario: $username');
  print('   Servidor: $server:$port');
  print('   Key: ${key.substring(0, 15)}...');
  print('========================================');

  // Crear cliente con ID simple
  final client = MqttServerClient(server, 'flutter_test_1');
  client.port = port;
  client.logging(on: true);
  client.keepAlivePeriod = 60;
  client.setProtocolV311();

  // Configurar mensaje de conexión
  final connMessage = MqttConnectMessage()
      .withClientIdentifier(client.clientIdentifier)
      .authenticateAs(username, key)
      .startClean();

  client.connectionMessage = connMessage;

  try {
    print('📡 Conectando...');

    // Intentar conectar
    await client.connect();

    // Verificar estado
    if (client.connectionStatus!.state == MqttConnectionState.connected) {
      print('✅ ¡CONECTADO EXITOSAMENTE!');

      // Probar suscripción
      print('📡 Suscribiendo a TEMP...');
      client.subscribe('$username/feeds/TEMP', MqttQos.atLeastOnce);

      // Escuchar mensajes
      client.updates!.listen((List<MqttReceivedMessage<MqttMessage>> messages) {
        for (MqttReceivedMessage<MqttMessage> message in messages) {
          final topic = message.topic;
          final payload = message.payload as MqttPublishMessage;
          final msg = MqttPublishPayload.bytesToStringAsString(payload.payload.message);
          print('📩 Mensaje recibido - Topic: $topic, Mensaje: $msg');
        }
      });

      print('⏳ Esperando 10 segundos por mensajes...');
      await Future.delayed(const Duration(seconds: 10));

      // Desconectar
      client.disconnect();
      print('👌 Desconectado');

    } else {
      print('❌ No se pudo conectar');
      print('   Estado: ${client.connectionStatus}');
    }

  } catch (e) {
    print('❌ Error de conexión: $e');
  }

  print('========================================');
  print('🏁 Prueba finalizada');
}