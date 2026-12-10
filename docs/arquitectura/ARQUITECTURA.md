# Arquitectura — Sistema de Gestión de Mantenimiento

Residencia Virgen de las Nieves · v2.0 · Diciembre 2026

## Componentes

- **APP MÓVIL (Flutter / APK)**: Drift (SQLite local), offline-first,
  sync HTTP/JSON, notificaciones con `flutter_local_notifications`.
- **APP ESCRITORIO (WPF .NET 8)**: MVVM, MaterialDesignInXaml,
  cliente HTTP de la API, QuestPDF.
- **API REST (ASP.NET Core 8)**: Controllers, Services, Dapper, JWT,
  Swagger, Serilog, Backups.
- **SQLite (PC)**: `residencia_pro.db` y `residencia_ppcl.db`.

Ambos clientes hablan con la API por HTTPS/JSON en el puerto 9888.
La API accede a las dos BD SQLite en el PC.

## ADRs (resumen)

- **ADR-001** — El PC es la fuente de verdad.
- **ADR-002** — Móvil offline-first en Flutter con Drift.
- **ADR-003** — WPF solo a través de la API (nunca conexión directa a BD).
- **ADR-004** — Dos BD SQLite independientes (`pro` y `ppcl`), sin FK cruzada;
  referencias por `uuid` validadas en la capa de servicio; sync en dos canales
  con marcas de agua (`server_seq`) independientes.
- **ADR-005** — Sync con UUID + tombstones + LWW (`updated_at` cliente,
  `server_seq` servidor).
- **ADR-006** — Seguridad: BCrypt + JWT + HTTPS en producción
  (HTTP solo en dev local).
- **ADR-007** — APK privado, firma con keystore propio, distribución por
  sideload (sin Play Store ni MDM).
