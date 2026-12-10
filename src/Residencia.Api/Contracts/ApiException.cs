namespace Residencia.Api.Contracts;

/// <summary>
/// Excepción de negocio. El ErrorHandlingMiddleware la convierte en
/// un ApiResult con el código HTTP, el código de error y el mensaje.
/// </summary>
public sealed class ApiException : Exception
{
    public int StatusCode { get; }
    public string Code { get; }
    public object? Detalles { get; }

    public ApiException(int statusCode, string code, string message, object? detalles = null)
        : base(message)
    {
        StatusCode = statusCode;
        Code = code;
        Detalles = detalles;
    }

    public static ApiException BadRequest(string code, string message, object? detalles = null)
        => new(400, code, message, detalles);

    public static ApiException Unauthorized(string code, string message)
        => new(401, code, message);

    public static ApiException Forbidden(string code, string message)
        => new(403, code, message);

    public static ApiException NotFound(string code, string message)
        => new(404, code, message);

    public static ApiException Conflict(string code, string message)
        => new(409, code, message);
}