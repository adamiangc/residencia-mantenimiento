using FluentValidation;
using Residencia.Api.DTOs.Auth;

namespace Residencia.Api.Validators;

public sealed class LoginRequestValidator : AbstractValidator<LoginRequest>
{
    public LoginRequestValidator()
    {
        RuleFor(x => x.Username).NotEmpty().MaximumLength(100);
        RuleFor(x => x.Password).NotEmpty().MinimumLength(4).MaximumLength(200);
    }
}