using FluentValidation;
using Residencia.Api.DTOs.Usuarios;
using Residencia.Api.Validation;

namespace Residencia.Api.Validators;

public sealed class CreateUsuarioRequestValidator : AbstractValidator<CreateUsuarioRequest>
{
    private static readonly string[] Roles = { "Administrador", "Tecnico", "Consulta" };

    public CreateUsuarioRequestValidator()
    {
        RuleFor(x => x.Username).NotEmpty().MinimumLength(3).MaximumLength(100)
            .Matches("^[a-zA-Z0-9_.-]+$");
        RuleFor(x => x.Password)
            .NotEmpty()
            .Must(PasswordPolicy.IsValid)
            .WithMessage(PasswordPolicy.Message);
        RuleFor(x => x.Rol).Must(r => Roles.Contains(r))
            .WithMessage("Rol debe ser Administrador, Tecnico o Consulta.");
    }
}