import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/mqtt_service.dart';

class GraficaScreen extends StatefulWidget {
  const GraficaScreen({super.key});

  @override
  State<GraficaScreen> createState() => _GraficaScreenState();
}

class _GraficaScreenState extends State<GraficaScreen> with WidgetsBindingObserver {
  final MQTTService _mqttService = MQTTService();

  List<FlSpot> temperaturaSpots = [];
  List<FlSpot> humedadSpots = [];

  int timeCounter = 0;
  double maxTemp = 30.0;
  double maxHum = 100.0;
  String tipoGrafico = 'temperatura';

  bool _isConnected = false;
  bool _listenersSetup = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectAndListen();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_isConnected) {
        _connectAndListen();
      }
    }
  }

  void _connectAndListen() async {
    // Conectar a MQTT (ahora maneja referencias internamente)
    bool connected = await _mqttService.connect();

    if (!mounted) return;

    setState(() {
      _isConnected = connected;
    });

    if (connected) {
      print('GraficaScreen: Conectado a MQTT');
      _setupListeners();
    } else {
      print('GraficaScreen: Error al conectar MQTT');
    }
  }

  void _setupListeners() {
    // Evitar configurar listeners múltiples veces
    if (_listenersSetup) return;
    _listenersSetup = true;

    // Escuchar temperatura
    _mqttService.temperaturaStream.listen((temp) {
      if (!mounted) return;

      setState(() {
        // Agregar nuevo punto
        temperaturaSpots.add(FlSpot(timeCounter.toDouble(), temp));

        // Mantener solo los últimos 20 puntos
        if (temperaturaSpots.length > 20) {
          temperaturaSpots.removeAt(0);
        }

        // Reajustar índices X para que siempre vayan de 0 a N
        for (int i = 0; i < temperaturaSpots.length; i++) {
          temperaturaSpots[i] = FlSpot(i.toDouble(), temperaturaSpots[i].y);
        }

        // Actualizar máximo si es necesario
        if (temp > maxTemp) {
          maxTemp = temp + 2;
        }

        timeCounter++;
      });
    });

    // Escuchar humedad
    _mqttService.humedadStream.listen((hum) {
      if (!mounted) return;

      setState(() {
        humedadSpots.add(FlSpot(timeCounter.toDouble(), hum));

        if (humedadSpots.length > 20) {
          humedadSpots.removeAt(0);
        }

        for (int i = 0; i < humedadSpots.length; i++) {
          humedadSpots[i] = FlSpot(i.toDouble(), humedadSpots[i].y);
        }

        if (hum > maxHum) {
          maxHum = hum + 5;
        }
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mqttService.removeReference(); // Importante: liberar la referencia
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Graficas en Tiempo Real'),
        actions: [
          // Indicador de conexión
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isConnected ? Colors.green : Colors.red,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  _isConnected ? 'Conectado' : 'Desconectado',
                  style: TextStyle(
                    fontSize: 12,
                    color: _isConnected ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildSelectorButton('Temperatura', 'temperatura'),
              _buildSelectorButton('Humedad', 'humedad'),
            ],
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Selector visual
            Container(
              height: 4,
              width: double.infinity,
              color: Colors.grey[300],
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: EdgeInsets.only(
                  left: tipoGrafico == 'temperatura' ? 0 : MediaQuery.of(context).size.width / 2,
                ),
                width: MediaQuery.of(context).size.width / 2,
                height: 4,
                color: tipoGrafico == 'temperatura' ? Colors.orange : Colors.blue,
              ),
            ),

            const SizedBox(height: 20),

            // Titulo del grafico actual
            Text(
              tipoGrafico == 'temperatura' ? 'Temperatura (°C)' : 'Humedad (%)',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            // Valor actual
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tipoGrafico == 'temperatura'
                    ? Colors.orange.withOpacity(0.1)
                    : Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: tipoGrafico == 'temperatura' ? Colors.orange : Colors.blue,
                  width: 2,
                ),
              ),
              child: Text(
                tipoGrafico == 'temperatura'
                    ? '${temperaturaSpots.isNotEmpty ? temperaturaSpots.last.y.toStringAsFixed(1) : '--'} °C'
                    : '${humedadSpots.isNotEmpty ? humedadSpots.last.y.toStringAsFixed(1) : '--'} %',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: tipoGrafico == 'temperatura' ? Colors.orange : Colors.blue,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Grafico
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: LineChart(
                    _buildChartData(),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Leyenda
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    color: tipoGrafico == 'temperatura' ? Colors.orange : Colors.blue,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    tipoGrafico == 'temperatura'
                        ? 'Temperatura °C'
                        : 'Humedad %',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),

            // Botón de reconexión manual
            if (!_isConnected)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: TextButton(
                  onPressed: _connectAndListen,
                  child: const Text('Reconectar'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectorButton(String text, String tipo) {
    final isSelected = tipoGrafico == tipo;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            tipoGrafico = tipo;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? (tipo == 'temperatura' ? Colors.orange : Colors.blue)
                : Colors.transparent,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[600],
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  LineChartData _buildChartData() {
    List<FlSpot> spots = tipoGrafico == 'temperatura'
        ? temperaturaSpots
        : humedadSpots;

    double maxY = tipoGrafico == 'temperatura' ? maxTemp : maxHum;
    double minY = tipoGrafico == 'temperatura' ? 15 : 40;

    Color lineColor = tipoGrafico == 'temperatura' ? Colors.orange : Colors.blue;

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: true,
        horizontalInterval: tipoGrafico == 'temperatura' ? 2 : 10,
        verticalInterval: 2,
      ),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            getTitlesWidget: (value, meta) {
              if (value.toInt() % 4 == 0) {
                return Text(
                  '${value.toInt()}',
                  style: const TextStyle(fontSize: 10),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            getTitlesWidget: (value, meta) {
              return Text(
                value.toInt().toString(),
                style: const TextStyle(fontSize: 10),
              );
            },
          ),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border.all(color: Colors.grey),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots.isEmpty ? [FlSpot(0, minY)] : spots,
          isCurved: true,
          color: lineColor,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            color: lineColor.withOpacity(0.2),
          ),
        ),
      ],
      minX: 0,
      maxX: spots.isEmpty ? 10 : (spots.length - 1).toDouble(),
      minY: minY,
      maxY: maxY,
    );
  }
}