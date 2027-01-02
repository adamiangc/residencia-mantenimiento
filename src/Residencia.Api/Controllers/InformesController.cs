using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Reports;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/informes")]
[Authorize(Roles = "Administrador,Consulta")]
public sealed class InformesController : ControllerBase
{
    private readonly IReportService _reports;
    public InformesController(IReportService reports) => _reports = reports;

    [HttpGet("mantenimientos")]
    public async Task<IActionResult> Mantenimientos(
        [FromQuery] string? inicio, [FromQuery] string? fin, CancellationToken ct)
    {
        var bytes = await _reports.MantenimientosAsync(inicio, fin, ct);
        return File(bytes, "application/pdf",
            $"mantenimientos_{DateTime.UtcNow:yyyyMMdd}.pdf");
    }

    [HttpGet("preventivos")]
    public async Task<IActionResult> Preventivos(
        [FromQuery] string? inicio, [FromQuery] string? fin, CancellationToken ct)
    {
        var bytes = await _reports.PreventivosAsync(inicio, fin, ct);
        return File(bytes, "application/pdf",
            $"preventivos_{DateTime.UtcNow:yyyyMMdd}.pdf");
    }

    [HttpGet("incidencias")]
    public async Task<IActionResult> Incidencias(
        [FromQuery] string? inicio, [FromQuery] string? fin, CancellationToken ct)
    {
        var bytes = await _reports.IncidenciasAsync(inicio, fin, ct);
        return File(bytes, "application/pdf",
            $"incidencias_{DateTime.UtcNow:yyyyMMdd}.pdf");
    }

    [HttpGet("inventario")]
    public async Task<IActionResult> Inventario(CancellationToken ct)
    {
        var bytes = await _reports.InventarioAsync(ct);
        return File(bytes, "application/pdf",
            $"inventario_{DateTime.UtcNow:yyyyMMdd}.pdf");
    }

    [HttpGet("ubicaciones")]
    public async Task<IActionResult> Ubicaciones(CancellationToken ct)
    {
        var bytes = await _reports.UbicacionesAsync(ct);
        return File(bytes, "application/pdf",
            $"ubicaciones_{DateTime.UtcNow:yyyyMMdd}.pdf");
    }

    [HttpGet("contactos")]
    public async Task<IActionResult> Contactos(CancellationToken ct)
    {
        var bytes = await _reports.ContactosAsync(ct);
        return File(bytes, "application/pdf",
            $"contactos_{DateTime.UtcNow:yyyyMMdd}.pdf");
    }

    [HttpGet("ppcl/{mes}")]
    public async Task<IActionResult> Ppcl(string mes, CancellationToken ct)
    {
        var bytes = await _reports.PpclMesAsync(mes, ct);
        return File(bytes, "application/pdf", $"ppcl_{mes}.pdf");
    }

    [HttpGet("estadisticas")]
    public async Task<IActionResult> Estadisticas(CancellationToken ct)
    {
        var bytes = await _reports.EstadisticasAsync(ct);
        return File(bytes, "application/pdf",
            $"estadisticas_{DateTime.UtcNow:yyyyMMdd}.pdf");
    }
}