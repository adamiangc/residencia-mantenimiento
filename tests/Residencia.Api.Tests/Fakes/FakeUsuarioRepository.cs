using Residencia.Api.Data;
using Residencia.Shared.Models;

namespace Residencia.Api.Tests.Fakes;

public sealed class FakeUsuarioRepository : IUsuarioRepository
{
    private readonly List<Usuario> _items = new();

    public IReadOnlyList<Usuario> Snapshot => _items;

    public void Seed(params Usuario[] users) => _items.AddRange(users);

    public Task<IReadOnlyList<Usuario>> GetAllAsync(CancellationToken ct = default)
        => Task.FromResult<IReadOnlyList<Usuario>>(
            _items.Where(u => !u.IsDeleted).ToList());

    public Task<Usuario?> GetByUuidAsync(string uuid, CancellationToken ct = default)
        => Task.FromResult(_items.FirstOrDefault(u => u.Uuid == uuid && !u.IsDeleted));

    public Task<Usuario?> GetByUsernameAsync(string username, CancellationToken ct = default)
        => Task.FromResult(_items.FirstOrDefault(u => u.Username == username && !u.IsDeleted));

    public Task<Usuario> InsertAsync(Usuario user, string actorUuid, CancellationToken ct = default)
    {
        _items.Add(user);
        return Task.FromResult(user);
    }

    public Task<Usuario> UpdateAsync(Usuario user, string actorUuid, CancellationToken ct = default)
        => Task.FromResult(user); // misma referencia en memoria

    public Task DeleteAsync(string uuid, string actorUuid, CancellationToken ct = default)
    {
        var u = _items.FirstOrDefault(x => x.Uuid == uuid);
        if (u != null) u.IsDeleted = true;
        return Task.CompletedTask;
    }

    public Task<long> CountActiveAsync(CancellationToken ct = default)
        => Task.FromResult((long)_items.Count(u => !u.IsDeleted && u.Activo));

    public Task<int> CountActiveAdminsAsync(CancellationToken ct = default)
        => Task.FromResult(_items.Count(
            u => !u.IsDeleted && u.Activo && u.Rol == "Administrador"));

    public Task UpdateLoginAttemptsAsync(string uuid, int intentos,
        string? bloqueadoHasta, CancellationToken ct = default)
    {
        var u = _items.FirstOrDefault(x => x.Uuid == uuid);
        if (u != null)
        {
            u.IntentosFallidos = intentos;
            u.BloqueadoHasta = bloqueadoHasta;
        }
        return Task.CompletedTask;
    }
}