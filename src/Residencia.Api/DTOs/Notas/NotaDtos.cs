using FluentValidation;
using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.Notas;

public sealed record NotaDto(
    string Uuid, string Titulo, string? Descripcion, string? Fecha, string? Hora,
    string Prioridad, string? UbicacionUuid, bool Completada, string? PausadoHasta,
    string FechaCreacion, string FechaModificacion)
{
    public static NotaDto From(Nota n) => new(
        n.Uuid, n.Titulo, n.Descripcion, n.Fecha, n.Hora, n.Prioridad,
        n.UbicacionUuid, n.Completada, n.PausadoHasta,
        n.FechaCreacion, n.FechaModificacion);
}

public sealed record CreateNotaRequest(
    string Titulo, string? Descripcion, string? Fecha, string? Hora,
    string Prioridad, string? UbicacionUuid);

public sealed record UpdateNotaRequest(
    string Titulo, string? Descripcion, string? Fecha, string? Hora,
    string Prioridad, string? UbicacionUuid, bool Completada, string? PausadoHasta);

public sealed record CompletarNotaRequest(bool Completada);

public sealed class CreateNotaRequestValidator : AbstractValidator<CreateNotaRequest>
{
    private static readonly string[] Prioridades = { "baja", "media", "alta" };

    public CreateNotaRequestValidator()
    {
        RuleFor(x => x.Titulo).NotEmpty().MaximumLength(200);
        RuleFor(x => x.Descripcion).MaximumLength(2000);
        RuleFor(x => x.Prioridad).Must(p => Prioridades.Contains(p))
            .WithMessage("Prioridad debe ser: baja, media o alta.");
    }
}

public sealed class UpdateNotaRequestValidator : AbstractValidator<UpdateNotaRequest>
{
    private static readonly string[] Prioridades = { "baja", "media", "alta" };

    public UpdateNotaRequestValidator()
    {
        RuleFor(x => x.Titulo).NotEmpty().MaximumLength(200);
        RuleFor(x => x.Descripcion).MaximumLength(2000);
        RuleFor(x => x.Prioridad).Must(p => Prioridades.Contains(p))
            .WithMessage("Prioridad debe ser: baja, media o alta.");
    }
}