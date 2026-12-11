namespace Residencia.Api.Backups;

public interface IBackupService
{
    Task<string> CreateAsync(string actor, CancellationToken ct = default);
    IReadOnlyList<BackupInfo> List();
    Task RestoreAsync(string nombre, string actor, CancellationToken ct = default);
    string GetPath(string nombre);
}

public sealed record BackupInfo(string Nombre, long TamanoBytes, DateTime FechaUtc);