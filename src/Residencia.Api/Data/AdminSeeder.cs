using Microsoft.Data.Sqlite;
using Microsoft.Extensions.Logging;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public static class AdminSeeder
{
    public static async Task SeedAsync(IServiceProvider sp)
    {
        using var scope = sp.CreateScope();
        var logger = scope.ServiceProvider.GetRequiredService<ILogger<Program>>();

        // 1) Migración idempotente de columnas nuevas (4.1)
        var db = scope.ServiceProvider.GetRequiredService<IDatabaseService>();
        await EnsureUsuariosColumnsAsync(db, logger);

        // 2) Seed admin inicial si no hay usuarios activos
        var repo = scope.ServiceProvider.GetRequiredService<IUsuarioRepository>();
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

    /// <summary>
    /// Añade las columnas <c>IntentosFallidos</c> y <c>BloqueadoHasta</c> a la tabla
    /// <c>Usuarios</c> si no existen (idempotente). Permite migrar BDs existentes
    /// sin recrearlas.
    /// </summary>
    private static async Task EnsureUsuariosColumnsAsync(IDatabaseService db, ILogger logger)
    {
        try
        {
            using var conn = db.CreateProConnection();
            var existing = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            using (var cmd = conn.CreateCommand())
            {
                cmd.CommandText = "PRAGMA table_info(Usuarios);";
                using var reader = await cmd.ExecuteReaderAsync();
                while (await reader.ReadAsync())
                {
                    // PRAGMA table_info: cid, name, type, notnull, dflt_value, pk
                    existing.Add(reader.GetString(1));
                }
            }

            if (!existing.Contains("IntentosFallidos"))
            {
                using var cmd = conn.CreateCommand();
                cmd.CommandText =
                    "ALTER TABLE Usuarios ADD COLUMN IntentosFallidos INTEGER NOT NULL DEFAULT 0;";
                await cmd.ExecuteNonQueryAsync();
                logger.LogInformation("Migración: añadida columna Usuarios.IntentosFallidos.");
            }
            if (!existing.Contains("BloqueadoHasta"))
            {
                using var cmd = conn.CreateCommand();
                cmd.CommandText = "ALTER TABLE Usuarios ADD COLUMN BloqueadoHasta TEXT;";
                await cmd.ExecuteNonQueryAsync();
                logger.LogInformation("Migración: añadida columna Usuarios.BloqueadoHasta.");
            }
        }
        catch (SqliteException ex)
        {
            logger.LogError(ex, "Error en la migración de Usuarios (continuando).");
        }
    }
}