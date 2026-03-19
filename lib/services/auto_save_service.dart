import 'dart:async';
import 'package:flutter/material.dart';
import 'database_service.dart';
import '../models/lectura_model.dart';
import 'mqtt_service.dart';

class AutoSaveService {
  static final AutoSaveService _instance = AutoSaveService._internal();
  factory AutoSaveService() => _instance;
  AutoSaveService._internal();

  final DatabaseService _dbService = DatabaseService();
  final MQTTService _mqttService = MQTTService();

  Timer? _timer;
  double _ultimaTemperatura = 0;
  double _ultimaHumedad = 0;
  bool _isRunning = false;
  StreamSubscription? _tempSubscription;
  StreamSubscription? _humSubscription;

  void startAutoSave() {
    if (_isRunning) {
      print('AutoSave: Ya estaba corriendo');
      return;
    }

    _isRunning = true;
    print('AutoSave: INICIANDO guardado cada 30 segundos');

    // Cancelar suscripciones anteriores si existen
    _tempSubscription?.cancel();
    _humSubscription?.cancel();

    // Escuchar datos actuales
    _tempSubscription = _mqttService.temperaturaStream.listen((temp) {
      _ultimaTemperatura = temp;
      print('AutoSave: Temperatura actualizada: $temp °C');
    });

    _humSubscription = _mqttService.humedadStream.listen((hum) {
      _ultimaHumedad = hum;
      print('AutoSave: Humedad actualizada: $hum %');
    });

    // Timer para guardar cada 30 segundos
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      print('AutoSave: Timer ejecutandose...');
      _guardarLectura();
    });
  }

  Future<void> _guardarLectura() async {
    print('AutoSave: Intentando guardar lectura...');
    print('   Temperatura actual: $_ultimaTemperatura');
    print('   Humedad actual: $_ultimaHumedad');

    if (_ultimaTemperatura == 0 && _ultimaHumedad == 0) {
      print('AutoSave: Aun sin datos, no se guarda');
      return;
    }

    print('AutoSave: Guardando T=$_ultimaTemperatura, H=$_ultimaHumedad');

    final lectura = Lectura(
      temperatura: _ultimaTemperatura,
      humedad: _ultimaHumedad,
      fecha: DateTime.now(),
    );

    await _dbService.insertLectura(lectura);
    print('AutoSave: Lectura guardada en BD');

    // Opcional: eliminar lecturas muy antiguas
    await _dbService.eliminarLecturasAntiguas();
  }

  void stopAutoSave() {
    _tempSubscription?.cancel();
    _humSubscription?.cancel();
    _timer?.cancel();
    _isRunning = false;
    print('AutoSave: Detenido');
  }
}