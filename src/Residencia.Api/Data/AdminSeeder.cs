using Microsoft.Data.Sqlite;
using Microsoft.Extensions.Logging;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public static class AdminSeeder
{
    // Seed inicial según PARTE 10: admin/admin. No cumple la política de
    // contraseñas a propósito: se fuerza el cambio en el primer login
    // (DebeCambiarPassword = true).
    private const string DefaultAdminUsername = "admin";
    private const string DefaultAdminPassword = "admin";

    public static async Task SeedAsync(IServiceProvider sp)
    {
        using var scope = sp.CreateScope();
        var logger = scope.ServiceProvider.GetRequiredService<ILogger<Program>>();

        // 1) Migraciones idempotentes
        var db = scope.ServiceProvider.GetRequiredService<IDatabaseService>();
        await EnsureUsuariosColumnsAsync(db, logger);
        await EnsureHistorialColumnsAsync(db, logger);

        // 2) Seed admin inicial si no hay usuarios activos
        var repo = scope.ServiceProvider.GetRequiredService<IUsuarioRepository>();
        if (await repo.CountActiveAsync() > 0) return;

        var admin = new Usuario
        {
            Uuid = Guid.NewGuid().ToString(),
            Username = DefaultAdminUsername,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(DefaultAdminPassword, workFactor: 12),
            Rol = "Administrador",
            Activo = true,
            DebeCambiarPassword = true,
        };
        await repo.InsertAsync(admin, actorUuid: "system");

        // NO logueamos la contraseña (PARTE 4: "Logs sin contraseñas").
        logger.LogWarning(
            "Seed: creado usuario 'admin' con la contraseña inicial por defecto. " +
            "Debe cambiarla en el primer login.");
    }

    private static async Task EnsureUsuariosColumnsAsync(IDatabaseService db, ILogger logger)
    {
        try
        {
            using var conn = db.CreateProConnection();
            var existing = await ReadColumnsAsync(conn, "Usuarios");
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

    private static async Task EnsureHistorialColumnsAsync(IDatabaseService db, ILogger logger)
    {
        try
        {
            using var conn = db.CreateProConnection();
            if (!await TableExistsAsync(conn, "Historial"))
            {
                logger.LogWarning(
                    "Migración: tabla Historial no existe todavía. Se omiten ALTERs.");
                return;
            }
            var existing = await ReadColumnsAsync(conn, "Historial");
            if (!existing.Contains("UsuarioUuid"))
            {
                using var cmd = conn.CreateCommand();
                cmd.CommandText = "ALTER TABLE Historial ADD COLUMN UsuarioUuid TEXT;";
                await cmd.ExecuteNonQueryAsync();
                logger.LogInformation("Migración: añadida columna Historial.UsuarioUuid.");
            }
        }
        catch (SqliteException ex)
        {
            logger.LogError(ex, "Error en la migración de Historial (continuando).");
        }
    }

    private static async Task<HashSet<string>> ReadColumnsAsync(SqliteConnection conn,
        string tableName)
    {
        var existing = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        using var cmd = conn.CreateCommand();
        cmd.CommandText = $"PRAGMA table_info({tableName});";
        using var reader = await cmd.ExecuteReaderAsync();
        while (await reader.ReadAsync())
            existing.Add(reader.GetString(1));
        return existing;
    }

    private static async Task<bool> TableExistsAsync(SqliteConnection conn, string tableName)
    {
        using var cmd = conn.CreateCommand();
        cmd.CommandText =
            "SELECT COUNT(*) FROM sqlite_master WHERE type='table' AND name=@name;";
        cmd.Parameters.AddWithValue("@name", tableName);
        var count = Convert.ToInt64(await cmd.ExecuteScalarAsync());
        return count > 0;
    }
}