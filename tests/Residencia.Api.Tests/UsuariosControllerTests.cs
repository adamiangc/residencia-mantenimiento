using System.Security.Claims;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Controllers;
using Residencia.Api.DTOs.Usuarios;
using Residencia.Api.Tests.Fakes;
using Residencia.Api.Validators;
using Residencia.Shared.Models;

namespace Residencia.Api.Tests;

public class UsuariosControllerTests
{
    private static UsuariosController Build(FakeUsuarioRepository repo,
        FakeAuditService? audit = null)
    {
        var c = new UsuariosController(
            repo,
            new CreateUsuarioRequestValidator(),
            new UpdateUsuarioRequestValidator(),
            audit ?? new FakeAuditService());
        var ctx = new DefaultHttpContext
        {
            User = new ClaimsPrincipal(new ClaimsIdentity(
                new[] { new Claim(ClaimTypes.NameIdentifier, "test-actor") },
                "Test"))
        };
        c.ControllerContext = new ControllerContext { HttpContext = ctx };
        return c;
    }

    private static Usuario Admin(string uuid, string username) => new()
    {
        Uuid = uuid,
        Username = username,
        PasswordHash = BCrypt.Net.BCrypt.HashPassword("admin"),
        Rol = "Administrador",
        Activo = true,
        DebeCambiarPassword = false,
    };

    [Fact]
    public async Task Delete_UltimoAdmin_DevuelveLastAdmin()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin("a1", "admin1"));
        var c = Build(repo);

        var ex = await Assert.ThrowsAsync<ApiException>(() =>
            c.Delete("a1", default));
        Assert.Equal("LAST_ADMIN", ex.Code);
    }

    [Fact]
    public async Task Delete_AdminCuandoHayDos_Ok_YAudita()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin("a1", "admin1"), Admin("a2", "admin2"));
        var audit = new FakeAuditService();
        var c = Build(repo, audit);

        var result = await c.Delete("a1", default);

        Assert.IsType<NoContentResult>(result);
        Assert.Contains(audit.Entries, e =>
            e.Accion == "DELETE" && e.Entidad == "Usuario" && e.EntidadId == "a1");
    }

    [Fact]
    public async Task Update_DegradarUltimoAdmin_DevuelveLastAdmin()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin("a1", "admin1"));
        var c = Build(repo);

        var req = new UpdateUsuarioRequest(null, "Tecnico", true, false);
        var ex = await Assert.ThrowsAsync<ApiException>(() =>
            c.Update("a1", req, default));
        Assert.Equal("LAST_ADMIN", ex.Code);
    }

    [Fact]
    public async Task Update_DesactivarUltimoAdmin_DevuelveLastAdmin()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin("a1", "admin1"));
        var c = Build(repo);

        var req = new UpdateUsuarioRequest(null, "Administrador", false, false);
        var ex = await Assert.ThrowsAsync<ApiException>(() =>
            c.Update("a1", req, default));
        Assert.Equal("LAST_ADMIN", ex.Code);
    }

    [Fact]
    public async Task Update_DegradarAdminCuandoHayDos_Ok()
    {
        var repo = new FakeUsuarioRepository();
        repo.Seed(Admin("a1", "admin1"), Admin("a2", "admin2"));
        var c = Build(repo);

        var req = new UpdateUsuarioRequest(null, "Tecnico", true, false);
        var result = await c.Update("a1", req, default);
        var ok = Assert.IsType<OkObjectResult>(result.Result);
        var apiResult = Assert.IsType<ApiResult<UsuarioDto>>(ok.Value);
        Assert.True(apiResult.Ok);
        Assert.Equal("Tecnico", apiResult.Data!.Rol);
    }

    [Fact]
    public async Task Create_AuditaElNuevoUsuario()
    {
        var repo = new FakeUsuarioRepository();
        var audit = new FakeAuditService();
        var c = Build(repo, audit);

        var req = new CreateUsuarioRequest("nuevo", "Abcdefg1", "Tecnico",
            Activo: true, DebeCambiarPassword: true);
        var result = await c.Create(req, default);

        Assert.IsType<CreatedAtActionResult>(result.Result);
        Assert.Contains(audit.Entries, e =>
            e.Accion == "CREATE" && e.Entidad == "Usuario");
    }
}