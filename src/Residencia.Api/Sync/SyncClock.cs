using Microsoft.Data.Sqlite;
using Residencia.Api.Data;

namespace Residencia.Api.Sync;

public sealed class SyncClock : ISyncClock
{
    private readonly IDatabaseService _db;
    private readonly object _gatePro  = new();
    private readonly object _gatePpcl = new();

    public SyncClock(IDatabaseService db) => _db = db;

    public long NextPro()  => Increment(_gatePro,  _db.CreateProConnection);
    public long NextPpcl() => Increment(_gatePpcl, _db.CreatePpclConnection);

    public long PeekPro()  => Peek(_db.CreateProConnection);
    public long PeekPpcl() => Peek(_db.CreatePpclConnection);

    private static long Increment(object gate, Func<SqliteConnection> open)
    {
        lock (gate)
        {
            using var conn = open();
            using var tx = conn.BeginTransaction();

            using (var cmd = conn.CreateCommand())
            {
                cmd.Transaction = tx;
                cmd.CommandText =
                    "UPDATE sync_seq SET value = value + 1 WHERE name = 'global';";
                cmd.ExecuteNonQuery();
            }

            long value;
            using (var cmd = conn.CreateCommand())
            {
                cmd.Transaction = tx;
                cmd.CommandText =
                    "SELECT value FROM sync_seq WHERE name = 'global';";
                value = Convert.ToInt64(cmd.ExecuteScalar() ?? 0L);
            }

            tx.Commit();
            return value;
        }
    }

    private static long Peek(Func<SqliteConnection> open)
    {
        using var conn = open();
        using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT value FROM sync_seq WHERE name = 'global';";
        return Convert.ToInt64(cmd.ExecuteScalar() ?? 0L);
    }
}