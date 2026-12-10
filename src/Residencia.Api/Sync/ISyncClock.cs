namespace Residencia.Api.Sync;

/// <summary>
/// Contador monotónico por BD (tabla sync_seq) que alimenta los valores
/// de ServerSeq. Base del protocolo de sincronización descrito en PARTE 5.
/// </summary>
public interface ISyncClock
{
    long NextPro();
    long NextPpcl();
    long PeekPro();
    long PeekPpcl();
}