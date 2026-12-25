import 'package:flutter_test/flutter_test.dart';

import 'package:residencia_mobile/data/local/local_sync_holder.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_local_repository.dart';

void main() {
  late LocalSyncHolder holder;
  late MaintenanceLocalRepository repo;

  setUp(() {
    holder = LocalSyncHolder.memory();
    repo = MaintenanceLocalRepository(holder.store);
  });

  tearDown(() async {
    await holder.dispose();
  });

  test('create inserta en SyncRecords y encola upsert', () async {
    final dto = await repo.create(
      ubicacionUuid: 'ub-1',
      descripcion: 'Test',
      tipo: 'Preventivo',
    );
    expect(dto.uuid, isNotEmpty);
    expect(dto.estado, 'Pendiente');

    final list = await repo.list();
    expect(list.items, hasLength(1));
    expect(list.items.first.descripcion, 'Test');

    final pending = await holder.store.pendingChanges();
    expect(pending, hasLength(1));
    expect(pending.first.entidad, 'Mantenimientos');
    expect(pending.first.accion, 'upsert');
    expect(pending.first.baseServerSeq, isNull);
  });

  test('finalizar cambia estado y deduplica outbox', () async {
    final dto = await repo.create(
      ubicacionUuid: 'ub-1',
      descripcion: 'Test',
      tipo: 'Preventivo',
    );
    await repo.finalizar(dto.uuid);

    final updated = await repo.getByUuid(dto.uuid);
    expect(updated.estado, 'Finalizado');
    expect(updated.finalizadoDesde, 'Movil');

    final pending = await holder.store.pendingChanges();
    expect(pending, hasLength(1), reason: 'dedup: solo un upsert pendiente');
    expect(pending.first.accion, 'upsert');
  });

  test('delete marca isDeleted y encola delete', () async {
    final dto = await repo.create(
      ubicacionUuid: 'ub-1',
      descripcion: 'Test',
      tipo: 'Preventivo',
    );
    await repo.delete(dto.uuid);

    final list = await repo.list();
    expect(list.items, isEmpty);

    final pending = await holder.store.pendingChanges();
    expect(pending, hasLength(1));
    expect(pending.first.accion, 'delete');
  });

  test('list filtra por estado y tecnico', () async {
    await repo.create(
        ubicacionUuid: 'u', descripcion: 'A', tipo: 'Preventivo', tecnico: 'Juan');
    await repo.create(
        ubicacionUuid: 'u', descripcion: 'B', tipo: 'Preventivo', tecnico: 'Pedro');
    final c = await repo.create(
        ubicacionUuid: 'u', descripcion: 'C', tipo: 'Preventivo');
    await repo.finalizar(c.uuid);

    final finalizados = await repo.list(estado: 'Finalizado');
    expect(finalizados.items, hasLength(1));
    expect(finalizados.items.first.descripcion, 'C');

    final juan = await repo.list(tecnico: 'Juan');
    expect(juan.items, hasLength(1));
    expect(juan.items.first.descripcion, 'A');
  });

  test('list pagina', () async {
    for (var i = 0; i < 25; i++) {
      await repo.create(
          ubicacionUuid: 'u', descripcion: 'T-$i', tipo: 'Preventivo');
    }
    final page1 = await repo.list(page: 1, pageSize: 10);
    expect(page1.items, hasLength(10));
    expect(page1.total, 25);
    expect(page1.hasMore, isTrue);

    final page3 = await repo.list(page: 3, pageSize: 10);
    expect(page3.items, hasLength(5));
    expect(page3.hasMore, isFalse);
  });
}