import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'dart:async';
import 'notificacion_service.dart';

class MQTTService {
  static const String _username = "clp7432";
  static const String _key = "aio_DxFf54gUIcOJt490ot661Fn5xJFz";
  static const String _server = "io.adafruit.com";
  static const int _port = 1883;

  static final MQTTService _instance = MQTTService._internal();
  factory MQTTService() => _instance;

  late MqttServerClient client;
  bool isConnected = false;

  static const String _temperaturaFeed = "clp7432/feeds/TEMP";
  static const String _humedadFeed = "clp7432/feeds/humedad";
  static const String _modoLEDFeed = "clp7432/feeds/modo_led";

  final StreamController<double> _temperaturaController = StreamController<double>.broadcast();
  final StreamController<double> _humedadController = StreamController<double>.broadcast();

  Stream<double> get temperaturaStream => _temperaturaController.stream;
  Stream<double> get humedadStream => _humedadController.stream;

  int _referenceCount = 0;

  MQTTService._internal();

  void addReference() {
    _referenceCount++;
    print('MQTT: Referencia agregada. Total: $_referenceCount');
  }

  void removeReference() {
    _referenceCount--;
    print('MQTT: Referencia removida. Total: $_referenceCount');
    if (_referenceCount <= 0 && isConnected) disconnect();
  }

  Future<bool> connect() async {
    if (isConnected) {
      addReference();
      return true;
    }

    try {
      print('MQTT: Conectando a $_server...');
      client = MqttServerClient(_server, 'flutter_client_1');
      client.port = _port;
      client.logging(on: true);
      client.keepAlivePeriod = 60;
      client.setProtocolV311();

      final connMessage = MqttConnectMessage()
          .withClientIdentifier(client.clientIdentifier)
          .authenticateAs(_username, _key)
          .startClean();

      client.connectionMessage = connMessage;
      await client.connect();

      if (client.connectionStatus!.state == MqttConnectionState.connected) {
        isConnected = true;
        print('MQTT: Conectado exitosamente');
        addReference();
        _subscribeToFeeds();
        return true;
      } else {
        print('MQTT: Error de conexion');
        return false;
      }
    } catch (e) {
      print('MQTT: Excepcion al conectar - $e');
      return false;
    }
  }

  void _subscribeToFeeds() {
    if (!isConnected) return;
    print('MQTT: Suscribiendo a feeds...');
    client.subscribe(_temperaturaFeed, MqttQos.atLeastOnce);
    client.subscribe(_humedadFeed, MqttQos.atLeastOnce);

    client.updates!.listen((List<MqttReceivedMessage<MqttMessage>> messages) {
      for (MqttReceivedMessage<MqttMessage> message in messages) {
        final topic = message.topic;
        final payload = message.payload as MqttPublishMessage;
        final messageString = MqttPublishPayload.bytesToStringAsString(payload.payload.message);

        print('MQTT: Mensaje recibido - Topic: $topic, Mensaje: $messageString');

        try {
          double valor = double.parse(messageString.trim());

          if (topic == _temperaturaFeed) {
            _temperaturaController.add(valor);
            print('MQTT: Temperatura emitida: $valor °C');
            if (valor > 25) {
              NotificacionService().enviar('Temperatura Alta', 'La temperatura es $valor°C');
            }
          } else if (topic == _humedadFeed) {
            _humedadController.add(valor);
            print('MQTT: Humedad emitida: $valor %');
          }
        } catch (e) {
          print('Error parseando valor: $messageString');
        }
      }
    });
  }

  void disconnect() {
    if (isConnected) {
      client.disconnect();
      isConnected = false;
      print('MQTT: Desconectado');
    }
  }

  Future<bool> publishModo(int modo) async {
    if (!isConnected) {
      bool connected = await connect();
      if (!connected) return false;
    }

    try {
      final builder = MqttClientPayloadBuilder();
      builder.addString(modo.toString());
      print('MQTT: Publicando modo $modo en $_modoLEDFeed');
      client.publishMessage(_modoLEDFeed, MqttQos.atLeastOnce, builder.payload!);
      return true;
    } catch (e) {
      print('MQTT: Error al publicar - $e');
      return false;
    }
  }

  void dispose() {}
}