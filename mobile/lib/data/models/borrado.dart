/// Tombstone: registro de borrado para sincronización PC ↔ móvil.
/// No hereda de SyncableEntity porque no es una entidad de dominio.
class Borrado {
  final String syncId;
  final String entidad;
  final String uuid;
  final DateTime fechaBorrado;
  final int serverSeq;

  Borrado({
    required this.syncId,
    required this.entidad,
    required this.uuid,
    required this.fechaBorrado,
    required this.serverSeq,
  });
}