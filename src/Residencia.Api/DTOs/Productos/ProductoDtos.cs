using FluentValidation;
using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.Productos;

public sealed record ProductoDto(
    string Uuid, string Codigo, string Descripcion, int Stock, int Minimo,
    bool BajoMinimo, string FechaCreacion, string FechaModificacion)
{
    public static ProductoDto From(Producto p) => new(
        p.Uuid, p.Codigo, p.Descripcion, p.Stock, p.Minimo,
        p.Stock <= p.Minimo, p.FechaCreacion, p.FechaModificacion);
}

public sealed record CreateProductoRequest(string Codigo, string Descripcion, int Stock, int Minimo);
public sealed record UpdateProductoRequest(string Codigo, string Descripcion, int Stock, int Minimo);

public sealed class CreateProductoRequestValidator : AbstractValidator<CreateProductoRequest>
{
    public CreateProductoRequestValidator()
    {
        RuleFor(x => x.Codigo).NotEmpty().MaximumLength(50);
        RuleFor(x => x.Descripcion).NotEmpty().MaximumLength(500);
        RuleFor(x => x.Stock).GreaterThanOrEqualTo(0);
        RuleFor(x => x.Minimo).GreaterThanOrEqualTo(0);
    }
}

public sealed class UpdateProductoRequestValidator : AbstractValidator<UpdateProductoRequest>
{
    public UpdateProductoRequestValidator()
    {
        RuleFor(x => x.Codigo).NotEmpty().MaximumLength(50);
        RuleFor(x => x.Descripcion).NotEmpty().MaximumLength(500);
        RuleFor(x => x.Stock).GreaterThanOrEqualTo(0);
        RuleFor(x => x.Minimo).GreaterThanOrEqualTo(0);
    }
}