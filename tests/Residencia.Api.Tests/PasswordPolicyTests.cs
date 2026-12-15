using Residencia.Api.DTOs.Auth;
using Residencia.Api.DTOs.Usuarios;
using Residencia.Api.Validators;

namespace Residencia.Api.Tests;

public class PasswordPolicyTests
{
    private readonly ChangePasswordRequestValidator _changeV = new();

    [Theory]
    [InlineData("abc")]       // < 8
    [InlineData("abcdefgh")]  // sin mayúscula
    [InlineData("ABCDEFGH")]  // sin minúscula
    [InlineData("Abcdefgh")]  // sin dígito
    public void ChangePassword_NewPassword_Invalida(string nueva)
    {
        var r = _changeV.Validate(new ChangePasswordRequest("actual", nueva));
        Assert.False(r.IsValid);
        Assert.Contains(r.Errors, e => e.ErrorMessage.Contains("8 caracteres"));
    }

    [Theory]
    [InlineData("Abcdefg1")]
    [InlineData("Password123")]
    [InlineData("MiClave2026")]
    public void ChangePassword_NewPassword_Valida(string nueva)
    {
        var r = _changeV.Validate(new ChangePasswordRequest("actual", nueva));
        Assert.True(r.IsValid);
    }

    [Fact]
    public void CreateUsuario_PasswordDebil_Invalida()
    {
        var v = new CreateUsuarioRequestValidator();
        var r = v.Validate(new CreateUsuarioRequest("nuevo", "abc", "Tecnico"));
        Assert.False(r.IsValid);
    }

    [Fact]
    public void CreateUsuario_PasswordValida_Ok()
    {
        var v = new CreateUsuarioRequestValidator();
        var r = v.Validate(new CreateUsuarioRequest("nuevo", "Abcdefg1", "Tecnico"));
        Assert.True(r.IsValid);
    }

    [Fact]
    public void UpdateUsuario_SinPassword_NoValidaPassword()
    {
        var v = new UpdateUsuarioRequestValidator();
        var r = v.Validate(new UpdateUsuarioRequest(null, "Tecnico", true, false));
        Assert.True(r.IsValid);
    }

    [Fact]
    public void UpdateUsuario_ConPasswordDebil_Invalida()
    {
        var v = new UpdateUsuarioRequestValidator();
        var r = v.Validate(new UpdateUsuarioRequest("abc", "Tecnico", true, false));
        Assert.False(r.IsValid);
    }
}