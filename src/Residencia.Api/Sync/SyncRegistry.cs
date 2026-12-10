namespace Residencia.Api.Sync;

/// <summary>
/// Metadatos de cada entidad sincronizable: nombre lógico, tabla física,
/// si vive en PPCL y qué columnas acepta del payload del cliente.
/// Todas las tablas comparten columnas de sync (Uuid, ServerSeq, IsDeleted,
/// DeletedAt, FechaModificacion, etc.), que el SyncService gestiona solo.
/// </summary>
public sealed record SyncEntityMeta(
    string Entidad,
    string Table,
    bool EsPpcl,
    string[] Columns);

public static class SyncRegistry
{
    public static readonly IReadOnlyDictionary<string, SyncEntityMeta> Entities =
        new Dictionary<string, SyncEntityMeta>(StringComparer.OrdinalIgnoreCase)
        {
            // ---------- residencia_pro.db ----------
            ["Usuarios"] = new("Usuarios", "Usuarios", false, new[]
            {
                "Username", "PasswordHash", "Rol", "Activo", "DebeCambiarPassword"
            }),
            ["Ubicaciones"] = new("Ubicaciones", "Ubicaciones", false, new[]
            {
                "Nombre", "Planta", "Tipo", "Semaforo"
            }),
            ["Mantenimientos"] = new("Mantenimientos", "Mantenimientos", false, new[]
            {
                "UbicacionUuid", "Descripcion", "Fecha", "FechaProgramada", "Tecnico",
                "Urgente", "Estado", "Tipo", "Categoria", "RecordatorioUuid",
                "FinalizadoDesde", "MotivoRechazo", "PausadoHasta"
            }),
            ["Recordatorios"] = new("Recordatorios", "Recordatorios", false, new[]
            {
                "Fecha", "UbicacionUuid", "Tipo", "Periodicidad", "Descripcion",
                "Activo", "PausadoHasta"
            }),
            ["Repuestos"] = new("Repuestos", "Repuestos", false, new[]
            {
                "Codigo", "Nombre", "Stock", "Minimo"
            }),
            ["Productos"] = new("Productos", "Productos", false, new[]
            {
                "Codigo", "Descripcion", "Stock", "Minimo"
            }),
            ["Contactos"] = new("Contactos", "Contactos", false, new[]
            {
                "Nombre", "Empresa", "Telefono", "Email", "Notas"
            }),
            ["PuntosMuestreo"] = new("PuntosMuestreo", "PuntosMuestreo", false, new[]
            {
                "Nombre"
            }),
            ["Notas"] = new("Notas", "Notas", false, new[]
            {
                "Titulo", "Descripcion", "Fecha", "Hora", "Prioridad",
                "UbicacionUuid", "Completada", "PausadoHasta"
            }),

            // ---------- residencia_ppcl.db ----------
            ["PpclPuntosTerminales"] = new("PpclPuntosTerminales", "PpclPuntosTerminales", true, new[]
            {
                "PuntoMuestreoUuid", "Fecha", "TFria", "TCal", "Cloro",
                "Estado", "Observaciones", "Firma", "Mes"
            }),
            ["PpclAperturaSemanal"] = new("PpclAperturaSemanal", "PpclAperturaSemanal", true, new[]
            {
                "PuntoMuestreoUuid", "Semana", "Fecha", "Observaciones", "Medidas",
                "PuntosAbiertos", "Estado", "Firma", "Mes"
            }),
            ["PpclPurgaAcumulador"] = new("PpclPurgaAcumulador", "PpclPurgaAcumulador", true, new[]
            {
                "PuntoMuestreoUuid", "Semana", "Fecha", "Observaciones",
                "Medidas", "Estado", "Firma", "Mes"
            }),
            ["PpclTurbidez"] = new("PpclTurbidez", "PpclTurbidez", true, new[]
            {
                "PuntoMuestreoUuid", "Semana", "Fecha", "TurbidezFria", "TurbidezCal",
                "Medidas", "PuntoRevisado", "Estado", "Firma", "Mes"
            }),
            ["PpclCloroPh"] = new("PpclCloroPh", "PpclCloroPh", true, new[]
            {
                "PuntoMuestreoUuid", "Fecha", "Cloro", "Ph",
                "Medidas", "PuntoRevisado", "Estado", "Firma", "Mes"
            }),
            ["PpclPurgaMensual"] = new("PpclPurgaMensual", "PpclPurgaMensual", true, new[]
            {
                "PuntoMuestreoUuid", "Fecha", "Observaciones",
                "Medidas", "Estado", "Firma", "Mes"
            }),
            ["PpclDepositosAfch"] = new("PpclDepositosAfch", "PpclDepositosAfch", true, new[]
            {
                "PuntoMuestreoUuid", "Semana", "Fecha", "Temperatura", "Deposito",
                "Medidas", "Estado", "Firma", "Mes"
            }),
            ["PpclAcumuladorRetorno"] = new("PpclAcumuladorRetorno", "PpclAcumuladorRetorno", true, new[]
            {
                "PuntoMuestreoUuid", "Fecha", "Acumulador", "Retorno",
                "Medidas", "Estado", "Firma", "Mes"
            }),
            ["PpclIncendios"] = new("PpclIncendios", "PpclIncendios", true, new[]
            {
                "PuntoMuestreoUuid", "Fecha", "Temperatura", "Cloro", "Ph",
                "Medidas", "Estado", "Firma", "Mes"
            }),
        };
}