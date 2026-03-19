import 'package:flutter/material.dart';
import '../services/mqtt_service.dart';

class ControlLEDScreen extends StatefulWidget {
  const ControlLEDScreen({super.key});

  @override
  State<ControlLEDScreen> createState() => _ControlLEDScreenState();
}

class _ControlLEDScreenState extends State<ControlLEDScreen> {
  int selectedMode = 0;
  bool isSending = false;
  bool isConnected = false;

  final MQTTService _mqttService = MQTTService();

  @override
  void initState() {
    super.initState();
    _connectToMQTT();
  }

  Future<void> _connectToMQTT() async {
    setState(() {
      isSending = true;
    });

    bool connected = await _mqttService.connect();

    setState(() {
      isConnected = connected;
      isSending = false;
    });

    if (!connected) {
      _showSnackBar(
        'Error al conectar con MQTT. Verifica tu configuracion.',
        Colors.red,
      );
    } else {
      _showSnackBar(
        'Conectado a Adafruit IO',
        Colors.green,
      );
    }
  }

  Future<void> _sendMode(int mode) async {
    setState(() {
      isSending = true;
    });

    if (!isConnected) {
      await _connectToMQTT();
    }

    bool success = await _mqttService.publishModo(mode);

    setState(() {
      isSending = false;
    });

    if (success) {
      _showSnackBar(
        'Modo ${_getModeName(mode)} enviado al ESP8266',
        Colors.green,
      );
    } else {
      _showSnackBar(
        'Error al enviar el modo. Verifica la conexion.',
        Colors.red,
      );
    }
  }

  String _getModeName(int modeId) {
    switch (modeId) {
      case 0: return 'Apagar';
      case 1: return 'Carro Fantastico';
      case 2: return 'Parpadeo';
      case 3: return 'Arcoiris';
      case 4: return 'Luces Corriendo';
      case 5: return 'Respiracion';
      default: return 'Desconocido';
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  final List<Map<String, dynamic>> modes = [
    {'id': 0, 'name': 'Apagar', 'icon': Icons.power_off, 'color': Colors.grey},
    {'id': 1, 'name': 'Carro Fantastico', 'icon': Icons.directions_car, 'color': Colors.orange},
    {'id': 2, 'name': 'Parpadeo', 'icon': Icons.flash_on, 'color': Colors.yellow},
    {'id': 3, 'name': 'Arcoiris', 'icon': Icons.gradient, 'color': Colors.purple},
    {'id': 4, 'name': 'Luces Corriendo', 'icon': Icons.bolt, 'color': Colors.blue},
    {'id': 5, 'name': 'Respiracion', 'icon': Icons.air, 'color': Colors.green},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Control LED - Modos'),
        actions: [
          Container(
            margin: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isConnected ? Colors.green : Colors.red,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  isConnected ? 'Conectado' : 'Desconectado',
                  style: TextStyle(
                    fontSize: 12,
                    color: isConnected ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Selecciona un modo de animacion:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: modes.length,
                itemBuilder: (context, index) {
                  final mode = modes[index];
                  final isSelected = selectedMode == mode['id'];

                  return GestureDetector(
                    onTap: isSending ? null : () async {
                      setState(() {
                        selectedMode = mode['id'];
                      });

                      await _sendMode(mode['id']);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? mode['color'].withOpacity(0.3)
                            : Colors.grey[200],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? mode['color']
                              : Colors.transparent,
                          width: 3,
                        ),
                        boxShadow: isSelected ? [
                          BoxShadow(
                            color: mode['color'].withOpacity(0.5),
                            blurRadius: 10,
                            spreadRadius: 2,
                          )
                        ] : null,
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  mode['icon'],
                                  size: 48,
                                  color: isSelected
                                      ? mode['color']
                                      : Colors.grey[600],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  mode['name'],
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? mode['color']
                                        : Colors.grey[800],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                if (isSelected)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Icon(
                                      Icons.check_circle,
                                      color: mode['color'],
                                      size: 20,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (isSending && isSelected)
                            const Positioned.fill(
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Modo actual:',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        modes.firstWhere((m) => m['id'] == selectedMode)['icon'],
                        color: modes.firstWhere((m) => m['id'] == selectedMode)['color'],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          modes.firstWhere((m) => m['id'] == selectedMode)['name'],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'ID: $selectedMode',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _mqttService.dispose();
    super.dispose();
  }


}