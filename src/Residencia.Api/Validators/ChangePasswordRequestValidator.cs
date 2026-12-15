using FluentValidation;
using Residencia.Api.DTOs.Auth;
using Residencia.Api.Validation;

namespace Residencia.Api.Validators;

public sealed class ChangePasswordRequestValidator : AbstractValidator<ChangePasswordRequest>
{
    public ChangePasswordRequestValidator()
    {
        RuleFor(x => x.CurrentPassword).NotEmpty();
        RuleFor(x => x.NewPassword)
            .NotEmpty()
            .Must(PasswordPolicy.IsValid)
            .WithMessage(PasswordPolicy.Message);
    }
}