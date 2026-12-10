using FluentValidation;
using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.Contactos;

public sealed record ContactoDto(
    string Uuid, string Nombre, string? Empresa, string? Telefono,
    string? Email, string? Notas, string FechaCreacion, string FechaModificacion)
{
    public static ContactoDto From(Contacto c) => new(
        c.Uuid, c.Nombre, c.Empresa, c.Telefono, c.Email, c.Notas,
        c.FechaCreacion, c.FechaModificacion);
}

public sealed record CreateContactoRequest(
    string Nombre, string? Empresa, string? Telefono, string? Email, string? Notas);

public sealed record UpdateContactoRequest(
    string Nombre, string? Empresa, string? Telefono, string? Email, string? Notas);

public sealed class CreateContactoRequestValidator : AbstractValidator<CreateContactoRequest>
{
    public CreateContactoRequestValidator()
    {
        RuleFor(x => x.Nombre).NotEmpty().MaximumLength(200);
        RuleFor(x => x.Empresa).MaximumLength(200);
        RuleFor(x => x.Telefono).MaximumLength(50);
        RuleFor(x => x.Email).MaximumLength(200).EmailAddress()
            .When(x => !string.IsNullOrWhiteSpace(x.Email));
        RuleFor(x => x.Notas).MaximumLength(2000);
    }
}

public sealed class UpdateContactoRequestValidator : AbstractValidator<UpdateContactoRequest>
{
    public UpdateContactoRequestValidator()
    {
        RuleFor(x => x.Nombre).NotEmpty().MaximumLength(200);
        RuleFor(x => x.Empresa).MaximumLength(200);
        RuleFor(x => x.Telefono).MaximumLength(50);
        RuleFor(x => x.Email).MaximumLength(200).EmailAddress()
            .When(x => !string.IsNullOrWhiteSpace(x.Email));
        RuleFor(x => x.Notas).MaximumLength(2000);
    }
}