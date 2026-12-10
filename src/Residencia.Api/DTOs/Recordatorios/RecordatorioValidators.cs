using FluentValidation;

namespace Residencia.Api.DTOs.Recordatorios;

public sealed class CreateRecordatorioRequestValidator : AbstractValidator<CreateRecordatorioRequest>
{
    public CreateRecordatorioRequestValidator()
    {
        RuleFor(x => x.UbicacionUuid).NotEmpty();
        RuleFor(x => x.Descripcion).MaximumLength(1000);
    }
}

public sealed class UpdateRecordatorioRequestValidator : AbstractValidator<UpdateRecordatorioRequest>
{
    public UpdateRecordatorioRequestValidator()
    {
        RuleFor(x => x.UbicacionUuid).NotEmpty();
        RuleFor(x => x.Descripcion).MaximumLength(1000);
    }
}