using Residencia.Api.Contracts;
using Residencia.Api.DTOs.Auth;
using Residencia.Api.Services;
using Residencia.Api.Tests.Fakes;
using Residencia.Shared.Models;

namespace Residencia.Api.Tests;

public class AuthServiceTests
{
    private static Usuario Admin(string uuid = "admin-uuid", string username = "admin") => new()
    {
        Uuid = uuid,
        Username = username,
        PasswordHash = BCrypt.Net.BCrypt.HashPassword("admin"),
        Rol = "Administrador",
        Activo = true,
        DebeCambiarPassword = false,
    };

    [Fact]
    public async Task Login_CuatroFallos_SiguenDandoInvalidCredentials()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin());
        var auth = new AuthService(repo, new FakeJwtTokenService());

        for (int i = 1; i <= 4; i++)
        {
            var ex = await Assert.ThrowsAsync<ApiException>(() =>
                auth.LoginAsync(new LoginRequest("admin", "mal")));
            Assert.Equal("INVALID_CREDENTIALS", ex.Code);
        }

        var stored = repo.Snapshot.Single();
        Assert.Equal(4, stored.IntentosFallidos);
        Assert.Null(stored.BloqueadoHasta);
    }

    [Fact]
    public async Task Login_QuintoFallo_BloqueaCuenta()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin());
        var auth = new AuthService(repo, new FakeJwtTokenService());

        for (int i = 1; i <= 4; i++)
            await Assert.ThrowsAsync<ApiException>(() =>
                auth.LoginAsync(new LoginRequest("admin", "mal")));

        // 5º fallo → USER_LOCKED (ya dispara el bloqueo)
        var exLock = await Assert.ThrowsAsync<ApiException>(() =>
            auth.LoginAsync(new LoginRequest("admin", "mal")));
        Assert.Equal("USER_LOCKED", exLock.Code);

        var stored = repo.Snapshot.Single();
        Assert.NotNull(stored.BloqueadoHasta);
        Assert.Equal(0, stored.IntentosFallidos); // reseteado tras bloquear
    }

    [Fact]
    public async Task Login_CuentaBloqueada_PasswordCorrecta_SigueBloqueada()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin());
        var auth = new AuthService(repo, new FakeJwtTokenService());

        for (int i = 1; i <= 5; i++)
            await Assert.ThrowsAsync<ApiException>(() =>
                auth.LoginAsync(new LoginRequest("admin", "mal")));

        // 6º intento con password correcta → USER_LOCKED
        var exLock = await Assert.ThrowsAsync<ApiException>(() =>
            auth.LoginAsync(new LoginRequest("admin", "admin")));
        Assert.Equal("USER_LOCKED", exLock.Code);
    }

    [Fact]
    public async Task Login_Exitoso_ReseteaIntentos()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin());
        var auth = new AuthService(repo, new FakeJwtTokenService());

        for (int i = 1; i <= 3; i++)
            await Assert.ThrowsAsync<ApiException>(() =>
                auth.LoginAsync(new LoginRequest("admin", "mal")));

        var resp = await auth.LoginAsync(new LoginRequest("admin", "admin"));
        Assert.NotEmpty(resp.Token);

        var stored = repo.Snapshot.Single();
        Assert.Equal(0, stored.IntentosFallidos);
        Assert.Null(stored.BloqueadoHasta);
    }

    [Fact]
    public async Task Login_BloqueoExpirado_PermiteLogin()
    {
        var repo = new FakeUsuarioRepository();
        var admin = Admin();
        admin.BloqueadoHasta = DateTime.UtcNow.AddMinutes(-1).ToString("o");
        repo.Seed(admin);
        var auth = new AuthService(repo, new FakeJwtTokenService());

        var resp = await auth.LoginAsync(new LoginRequest("admin", "admin"));
        Assert.NotEmpty(resp.Token);
    }
}