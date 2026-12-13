namespace Residencia.Api.DTOs.Dashboard;

public sealed record DashboardDto(
    string GeneradoUtc,
    DashboardMantenimientos Mantenimientos,
    DashboardInventario Inventario,
    DashboardRecordatorios Recordatorios,
    DashboardPpcl Ppcl);

public sealed record DashboardMantenimientos(
    int Total,
    int Pendientes,
    int EnCurso,
    int Finalizados,
    int Urgentes,
    int Vencidos,
    int Proximos7Dias,
    IReadOnlyList<MantenimientoResumenDto> Proximos);

public sealed record MantenimientoResumenDto(
    string Uuid,
    string Descripcion,
    string? UbicacionNombre,
    string? FechaProgramada,
    string Estado,
    bool Urgente,
    string Tipo);

public sealed record DashboardInventario(
    int ProductosBajoMinimo,
    int RepuestosBajoMinimo,
    IReadOnlyList<InventarioAlertaDto> Alertas);

public sealed record InventarioAlertaDto(
    string Tipo,
    string Codigo,
    string Descripcion,
    int Stock,
    int Minimo);

public sealed record DashboardRecordatorios(
    int Activos,
    int Proximos7Dias,
    IReadOnlyList<RecordatorioResumenDto> Proximos);

public sealed record RecordatorioResumenDto(
    string Uuid,
    string? Fecha,
    string? Descripcion,
    string? Periodicidad,
    string? Tipo);

public sealed record DashboardPpcl(
    string Mes,
    int TotalRegistros,
    IReadOnlyDictionary<string, int> PorTabla);