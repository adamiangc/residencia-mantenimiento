namespace Residencia.Api.Validation;

/// <summary>
/// Política centralizada de contraseñas (PARTE 4).
/// Requisitos: mínimo 8 caracteres, al menos una mayúscula, una minúscula y un dígito.
/// </summary>
public static class PasswordPolicy
{
    public const int MinLength = 8;
    public const int MaxLength = 200;

    /// <summary>Mensaje de error estándar (para FluentValidation y UI).</summary>
    public const string Message =
        "La contraseña debe tener al menos 8 caracteres, una mayúscula, una minúscula y un dígito.";

    public static bool IsValid(string? password) =>
        !string.IsNullOrEmpty(password) &&
        password.Length >= MinLength &&
        password.Length <= MaxLength &&
        password.Any(char.IsUpper) &&
        password.Any(char.IsLower) &&
        password.Any(char.IsDigit);
}