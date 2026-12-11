using Microsoft.Data.Sqlite;

namespace Residencia.Api.Data;

public sealed class DatabaseService : IDatabaseService
{
    private readonly ILogger<DatabaseService> _logger;

    public DatabaseService(IConfiguration cfg, IWebHostEnvironment env, ILogger<DatabaseService> logger)
    {
        _logger = logger;
        ProPath = Resolve(cfg["Db:ProPath"] ?? "data/residencia_pro.db", env.ContentRootPath);
        PpclPath = Resolve(cfg["Db:PpclPath"] ?? "data/residencia_ppcl.db", env.ContentRootPath);

        EnsureDirectory(ProPath);
        EnsureDirectory(PpclPath);

        _logger.LogInformation("BD pro : {Path}", ProPath);
        _logger.LogInformation("BD ppcl: {Path}", PpclPath);
    }

    public string ProPath { get; }
    public string PpclPath { get; }

    public SqliteConnection CreateProConnection() => Open(ProPath);
    public SqliteConnection CreatePpclConnection() => Open(PpclPath);

    private static SqliteConnection Open(string path)
    {
        var csb = new SqliteConnectionStringBuilder
        {
            DataSource = path,
            Mode = SqliteOpenMode.ReadWriteCreate,
            Cache = SqliteCacheMode.Shared,
            Pooling = false,          // ← NUEVO: no retener el fichero
        };
        var conn = new SqliteConnection(csb.ToString());
        conn.Open();
        using var cmd = conn.CreateCommand();
        cmd.CommandText = """
        PRAGMA journal_mode = WAL;
        PRAGMA synchronous = NORMAL;
        PRAGMA foreign_keys = ON;
        PRAGMA wal_autocheckpoint = 1000;
        """;
        cmd.ExecuteNonQuery();
        return conn;
    }
    /// <summary>
    /// Resuelve rutas relativas contra la raíz del repo (dos niveles
    /// por encima de src/Residencia.Api). Rutas absolutas se respetan.
    /// </summary>
    private static string Resolve(string configured, string baseDir)
        => Path.IsPathRooted(configured)
            ? configured
            : Path.GetFullPath(Path.Combine(baseDir, "..", "..", configured));

    private static void EnsureDirectory(string path)
    {
        var dir = Path.GetDirectoryName(path);
        if (!string.IsNullOrEmpty(dir)) Directory.CreateDirectory(dir);
    }
}