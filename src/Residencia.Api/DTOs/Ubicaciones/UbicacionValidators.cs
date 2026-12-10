using FluentValidation;

namespace Residencia.Api.DTOs.Ubicaciones;

public sealed class CreateUbicacionRequestValidator : AbstractValidator<CreateUbicacionRequest>
{
    public CreateUbicacionRequestValidator()
    {
        RuleFor(x => x.Nombre).NotEmpty().MaximumLength(150);
        RuleFor(x => x.Planta).MaximumLength(50);
        RuleFor(x => x.Tipo).MaximumLength(50);
        RuleFor(x => x.Semaforo).MaximumLength(20);
    }
}

public sealed class UpdateUbicacionRequestValidator : AbstractValidator<UpdateUbicacionRequest>
{
    public UpdateUbicacionRequestValidator()
    {
        RuleFor(x => x.Nombre).NotEmpty().MaximumLength(150);
        RuleFor(x => x.Planta).MaximumLength(50);
        RuleFor(x => x.Tipo).MaximumLength(50);
        RuleFor(x => x.Semaforo).MaximumLength(20);
    }
}