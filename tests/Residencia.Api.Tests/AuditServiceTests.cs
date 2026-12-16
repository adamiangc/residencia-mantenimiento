using Residencia.Api.Services;
using Residencia.Api.Tests.Fakes;

namespace Residencia.Api.Tests;

public class AuditServiceTests
{
    [Fact]
    public async Task Registrar_GuardaEnHistorial()
    {
        var repo = new FakeHistorialRepository();
        var svc = new AuditService(repo);

        await svc.RegistrarAsync("actor-uuid", "LOGIN", "Auth", "user-uuid");

        var h = Assert.Single(repo.Items);
        Assert.Equal("LOGIN", h.Accion);
        Assert.Equal("Auth", h.Entidad);
        Assert.Equal("user-uuid", h.EntidadId);
        Assert.Equal("actor-uuid", h.UsuarioUuid);
        Assert.NotNull(h.FechaHora);
        Assert.True(DateTime.TryParse(h.FechaHora, out _));
    }

    [Fact]
    public async Task Registrar_ConDetalleYEntidadId_LosGuarda()
    {
        var repo = new FakeHistorialRepository();
        var svc = new AuditService(repo);

        await svc.RegistrarAsync("actor", "FINALIZAR", "Mantenimiento",
            entidadId: "mant-uuid", detalle: "Movil");

        var h = Assert.Single(repo.Items);
        Assert.Equal("mant-uuid", h.EntidadId);
        Assert.Equal("Movil", h.Detalle);
    }

    [Fact]
    public async Task Registrar_SinOpcionales_LosDejaNull()
    {
        var repo = new FakeHistorialRepository();
        var svc = new AuditService(repo);

        await svc.RegistrarAsync(null, "LOGOUT", "Auth");

        var h = Assert.Single(repo.Items);
        Assert.Null(h.EntidadId);
        Assert.Null(h.Detalle);
        Assert.Null(h.UsuarioUuid);
    }
}