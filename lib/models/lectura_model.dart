class Lectura {
  int? id;
  double temperatura;
  double humedad;
  DateTime fecha;

  Lectura({
    this.id,
    required this.temperatura,
    required this.humedad,
    required this.fecha,
  });

  // Convertir de Map a objeto
  factory Lectura.fromMap(Map<String, dynamic> map) {
    return Lectura(
      id: map['id'],
      temperatura: map['temperatura'],
      humedad: map['humedad'],
      fecha: DateTime.parse(map['fecha']),
    );
  }

  // Convertir de objeto a Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'temperatura': temperatura,
      'humedad': humedad,
      'fecha': fecha.toIso8601String(),
    };
  }
}