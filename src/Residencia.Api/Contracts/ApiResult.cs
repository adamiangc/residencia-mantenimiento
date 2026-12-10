namespace Residencia.Api.Contracts;

/// <summary>
/// Respuesta de error uniforme para todos los endpoints.
/// </summary>
public sealed record ApiResult(
    bool Ok,
    string? Error = null,
    string? Mensaje = null,
    object? Detalles = null)
{
    public static ApiResult Fail(string error, string mensaje, object? detalles = null)
        => new(false, error, mensaje, detalles);
}

/// <summary>
/// Respuesta tipada con datos (Swagger resuelve T correctamente).
/// </summary>
public sealed record ApiResult<T>(
    bool Ok,
    T? Data = default,
    string? Error = null,
    string? Mensaje = null,
    object? Detalles = null)
{
    public static ApiResult<T> Success(T data)
        => new(true, data);

    public static ApiResult<T> Fail(string error, string mensaje, object? detalles = null)
        => new(false, default, error, mensaje, detalles);
}

/// <summary>
/// Respuesta paginada. Data es la colección de la página solicitada.
/// </summary>
public sealed record ApiPagedResult<T>(
    bool Ok,
    T? Data,
    int Page,
    int PageSize,
    long Total)
{
    public static ApiPagedResult<T> Success(T data, int page, int pageSize, long total)
        => new(true, data, page, pageSize, total);
}