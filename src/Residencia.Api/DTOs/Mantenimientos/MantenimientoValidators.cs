using FluentValidation;

namespace Residencia.Api.DTOs.Mantenimientos;

public sealed class CreateMantenimientoRequestValidator : AbstractValidator<CreateMantenimientoRequest>
{
    public CreateMantenimientoRequestValidator()
    {
        RuleFor(x => x.UbicacionUuid).NotEmpty();
        RuleFor(x => x.Descripcion).NotEmpty().MaximumLength(1000);
        RuleFor(x => x.Tipo).Must(t => t is "Preventivo" or "Correctivo")
            .WithMessage("Tipo debe ser 'Preventivo' o 'Correctivo'.");
    }
}

public sealed class UpdateMantenimientoRequestValidator : AbstractValidator<UpdateMantenimientoRequest>
{
    public UpdateMantenimientoRequestValidator()
    {
        RuleFor(x => x.UbicacionUuid).NotEmpty();
        RuleFor(x => x.Descripcion).NotEmpty().MaximumLength(1000);
        RuleFor(x => x.Tipo).Must(t => t is "Preventivo" or "Correctivo");
    }
}

public sealed class RechazarMantenimientoRequestValidator : AbstractValidator<RechazarMantenimientoRequest>
{
    public RechazarMantenimientoRequestValidator()
    {
        RuleFor(x => x.MotivoRechazo).NotEmpty().MaximumLength(1000);
    }
}