using FluentValidation;
using Residencia.Api.DTOs.Usuarios;

namespace Residencia.Api.Validators;

public sealed class UpdateUsuarioRequestValidator : AbstractValidator<UpdateUsuarioRequest>
{
    private static readonly string[] Roles = { "Administrador", "Tecnico", "Consulta" };
    public UpdateUsuarioRequestValidator()
    {
        When(x => !string.IsNullOrEmpty(x.Password), () =>
            RuleFor(x => x.Password!).MinimumLength(6).MaximumLength(200));
        RuleFor(x => x.Rol).Must(r => Roles.Contains(r));
    }
}