using FluentValidation;
using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.PuntosMuestreo;

public sealed record PuntoMuestreoDto(
    string Uuid, string Nombre, string FechaCreacion, string FechaModificacion)
{
    public static PuntoMuestreoDto From(PuntoMuestreo p) => new(
        p.Uuid, p.Nombre, p.FechaCreacion, p.FechaModificacion);
}

public sealed record CreatePuntoMuestreoRequest(string Nombre);
public sealed record UpdatePuntoMuestreoRequest(string Nombre);

public sealed class CreatePuntoMuestreoRequestValidator : AbstractValidator<CreatePuntoMuestreoRequest>
{
    public CreatePuntoMuestreoRequestValidator()
    {
        RuleFor(x => x.Nombre).NotEmpty().MaximumLength(200);
    }
}

public sealed class UpdatePuntoMuestreoRequestValidator : AbstractValidator<UpdatePuntoMuestreoRequest>
{
    public UpdatePuntoMuestreoRequestValidator()
    {
        RuleFor(x => x.Nombre).NotEmpty().MaximumLength(200);
    }
}