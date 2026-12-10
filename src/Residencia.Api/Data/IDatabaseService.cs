using Microsoft.Data.Sqlite;

namespace Residencia.Api.Data;

/// <summary>
/// Fábrica de conexiones a las dos BD SQLite. Cada llamada crea una
/// conexión nueva con los PRAGMAs obligatorios aplicados.
/// </summary>
public interface IDatabaseService
{
    string ProPath { get; }
    string PpclPath { get; }

    SqliteConnection CreateProConnection();
    SqliteConnection CreatePpclConnection();
}