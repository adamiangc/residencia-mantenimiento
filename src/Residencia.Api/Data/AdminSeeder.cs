using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public static class AdminSeeder
{
    public static async Task SeedAsync(IServiceProvider sp)
    {
        using var scope = sp.CreateScope();
        var repo = scope.ServiceProvider.GetRequiredService<IUsuarioRepository>();
        var logger = scope.ServiceProvider.GetRequiredService<ILogger<Program>>();

        if (await repo.CountActiveAsync() > 0) return;

        var admin = new Usuario
        {
            Uuid = Guid.NewGuid().ToString(),
            Username = "admin",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("admin"),
            Rol = "Administrador",
            Activo = true,
            DebeCambiarPassword = true,
        };
        await repo.InsertAsync(admin, actorUuid: "system");
        logger.LogWarning(
            "Seed: creado usuario 'admin' con contraseña 'admin'. Debe cambiarla en el primer login.");
    }
}