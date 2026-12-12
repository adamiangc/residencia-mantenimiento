# Protocolo de sincronización PC ↔ móvil

v1.0 · Diciembre 2026 · Residencia Virgen de las Nieves

## Principios

1. **El PC es la fuente de verdad.** La API aplica las escrituras y decide conflictos.
2. **El móvil es offline-first.** Todos los cambios se hacen en local y se encolan.
3. **Sync por lotes.** Una sola petición `POST /api/sync` sube cambios pendientes
   y descarga los del servidor desde la última marca de agua.
4. **Last-Write-Wins (LWW) por `ServerSeq`.** Cada escritura del servidor incrementa
   `sync_seq` en la BD correspondiente y estampa ese valor en `ServerSeq`.
5. **Tombstones explícitos.** Cada borrado escribe en `Borrados` y marca la fila
   con `IsDeleted=1`. El cliente nunca borra filas físicamente por el sync.
6. **Dos canales independientes.** `residencia_pro.db` y `residencia_ppcl.db` tienen
   su propio `sync_seq` y su propia marca de agua en el cliente.

## Flujo de una sincronización
