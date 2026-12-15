using FluentValidation;
using Residencia.Api.DTOs.Usuarios;
using Residencia.Api.Validation;

namespace Residencia.Api.Validators;

public sealed class UpdateUsuarioRequestValidator : AbstractValidator<UpdateUsuarioRequest>
{
    private static readonly string[] Roles = { "Administrador", "Tecnico", "Consulta" };

    public UpdateUsuarioRequestValidator()
    {
        When(x => !string.IsNullOrEmpty(x.Password), () =>
            RuleFor(x => x.Password!)
                .Must(PasswordPolicy.IsValid)
                .WithMessage(PasswordPolicy.Message));
        RuleFor(x => x.Rol).Must(r => Roles.Contains(r))
            .WithMessage("Rol debe ser Administrador, Tecnico o Consulta.");
    }
}