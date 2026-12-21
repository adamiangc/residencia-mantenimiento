enum AvisoTipo { tareas, notas, recordatorios, stock }

class AvisoItem {
  final AvisoTipo tipo;
  final String uuid;
  final String titulo;
  final String? subtitulo;
  final DateTime? fecha;
  final bool urgente;

  const AvisoItem({
    required this.tipo,
    required this.uuid,
    required this.titulo,
    this.subtitulo,
    this.fecha,
    this.urgente = false,
  });
}

class AvisoResumen {
  final int tareas;
  final int notas;
  final int recordatorios;
  final int stockCritico;

  const AvisoResumen({
    this.tareas = 0,
    this.notas = 0,
    this.recordatorios = 0,
    this.stockCritico = 0,
  });

  int get total => tareas + notas + recordatorios + stockCritico;
  bool get isEmpty => total == 0;
}