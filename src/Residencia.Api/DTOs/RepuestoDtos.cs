using FluentValidation;
using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.Repuestos;

public sealed record RepuestoDto(
    string Uuid, string Codigo, string Nombre, int Stock, int Minimo,
    bool BajoMinimo, string FechaCreacion, string FechaModificacion)
{
    public static RepuestoDto From(Repuesto r) => new(
        r.Uuid, r.Codigo, r.Nombre, r.Stock, r.Minimo,
        r.Stock <= r.Minimo, r.FechaCreacion, r.FechaModificacion);
}

public sealed record CreateRepuestoRequest(string Codigo, string Nombre, int Stock, int Minimo);
public sealed record UpdateRepuestoRequest(string Codigo, string Nombre, int Stock, int Minimo);

public sealed class CreateRepuestoRequestValidator : AbstractValidator<CreateRepuestoRequest>
{
    public CreateRepuestoRequestValidator()
    {
        RuleFor(x => x.Codigo).NotEmpty().MaximumLength(50);
        RuleFor(x => x.Nombre).NotEmpty().MaximumLength(200);
        RuleFor(x => x.Stock).GreaterThanOrEqualTo(0);
        RuleFor(x => x.Minimo).GreaterThanOrEqualTo(0);
    }
}

public sealed class UpdateRepuestoRequestValidator : AbstractValidator<UpdateRepuestoRequest>
{
    public UpdateRepuestoRequestValidator()
    {
        RuleFor(x => x.Codigo).NotEmpty().MaximumLength(50);
        RuleFor(x => x.Nombre).NotEmpty().MaximumLength(200);
        RuleFor(x => x.Stock).GreaterThanOrEqualTo(0);
        RuleFor(x => x.Minimo).GreaterThanOrEqualTo(0);
    }
}