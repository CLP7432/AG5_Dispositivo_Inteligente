import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/database_service.dart';
import '../services/auto_save_service.dart';
import '../models/lectura_model.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  final DatabaseService _dbService = DatabaseService();
  final AutoSaveService _autoSaveService = AutoSaveService();

  List<Lectura> _lecturas = [];
  bool _isLoading = true;
  String _vistaActual = 'lista'; // 'lista' o 'grafica'

  @override
  void initState() {
    super.initState();
    _cargarLecturas();
    _autoSaveService.startAutoSave();
  }

  Future<void> _cargarLecturas() async {
    setState(() {
      _isLoading = true;
    });

    final lecturas = await _dbService.getLecturas();

    setState(() {
      _lecturas = lecturas;
      _isLoading = false;
    });
  }

  Future<void> _eliminarTodas() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar historial'),
        content: const Text('¿Estás seguro de eliminar todas las lecturas?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              final db = await _dbService.database;
              await db.delete('lecturas');
              Navigator.pop(context);
              _cargarLecturas();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Lecturas'),
        actions: [
          // Selector de vista
          IconButton(
            icon: Icon(_vistaActual == 'lista' ? Icons.show_chart : Icons.list),
            onPressed: () {
              setState(() {
                _vistaActual = _vistaActual == 'lista' ? 'grafica' : 'lista';
              });
            },
            tooltip: _vistaActual == 'lista' ? 'Ver gráfica' : 'Ver lista',
          ),
          // Botón de recargar
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarLecturas,
          ),
          // Botón de eliminar todo
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: _lecturas.isEmpty ? null : _eliminarTodas,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _lecturas.isEmpty
          ? _buildEmptyState()
          : _vistaActual == 'lista'
          ? _buildLista()
          : _buildGrafica(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No hay lecturas guardadas',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Las lecturas se guardarán automáticamente\ncada 5 minutos',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLista() {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _lecturas.length,
      itemBuilder: (context, index) {
        final lectura = _lecturas[index];
        final fechaFormateada = DateFormat('dd/MM/yyyy HH:mm').format(lectura.fecha);

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: lectura.temperatura > 25 ? Colors.red : Colors.blue,
              child: Text(
                '${index + 1}',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            title: Text('$fechaFormateada'),
            subtitle: Row(
              children: [
                Expanded(
                  child: Text('🌡️ ${lectura.temperatura.toStringAsFixed(1)}°C'),
                ),
                Expanded(
                  child: Text('💧 ${lectura.humedad.toStringAsFixed(1)}%'),
                ),
              ],
            ),
            trailing: lectura.temperatura > 25
                ? const Icon(Icons.warning, color: Colors.red)
                : null,
          ),
        );
      },
    );
  }

  Widget _buildGrafica() {
    // Preparar datos para la gráfica
    final spotsTemperatura = <FlSpot>[];
    final spotsHumedad = <FlSpot>[];

    for (int i = 0; i < _lecturas.length; i++) {
      spotsTemperatura.add(FlSpot(i.toDouble(), _lecturas[i].temperatura));
      spotsHumedad.add(FlSpot(i.toDouble(), _lecturas[i].humedad));
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: true),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index >= 0 && index < _lecturas.length) {
                          return Text(
                            '${index + 1}',
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: true),
                lineBarsData: [
                  LineChartBarData(
                    spots: spotsTemperatura,
                    isCurved: true,
                    color: Colors.orange,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.orange.withOpacity(0.2),
                    ),
                  ),
                  LineChartBarData(
                    spots: spotsHumedad,
                    isCurved: true,
                    color: Colors.blue,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.blue.withOpacity(0.2),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Leyenda
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem('Temperatura', Colors.orange),
              const SizedBox(width: 20),
              _buildLegendItem('Humedad', Colors.blue),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String text, Color color) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(text),
      ],
    );
  }

  @override
  void dispose() {

    super.dispose();
  }
}