using System.Text.Json;
using Residencia.Api.Contracts;

namespace Residencia.Api.Middleware;

/// <summary>
/// Convierte cualquier excepción no controlada en una respuesta JSON
/// uniforme. Distingue ApiException (errores de negocio) de errores
/// internos (500).
/// </summary>
public sealed class ErrorHandlingMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<ErrorHandlingMiddleware> _logger;
    private static readonly JsonSerializerOptions JsonOpts = new(JsonSerializerDefaults.Web);

    public ErrorHandlingMiddleware(RequestDelegate next, ILogger<ErrorHandlingMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext ctx)
    {
        try
        {
            await _next(ctx);
        }
        catch (ApiException ex)
        {
            await WriteAsync(ctx, ex.StatusCode,
                ApiResult.Fail(ex.Code, ex.Message, ex.Detalles));
        }
        catch (Exception ex)
        {
            if (ctx.Response.HasStarted) throw;
            _logger.LogError(ex, "Error no controlado en {Method} {Path}", ctx.Request.Method, ctx.Request.Path);
            await WriteAsync(ctx, 500,
                ApiResult.Fail("INTERNAL_ERROR", "Se produjo un error interno."));
        }
    }

    private static async Task WriteAsync(HttpContext ctx, int status, ApiResult body)
    {
        if (ctx.Response.HasStarted) return;
        ctx.Response.Clear();
        ctx.Response.StatusCode = status;
        ctx.Response.ContentType = "application/json; charset=utf-8";
        await ctx.Response.WriteAsync(JsonSerializer.Serialize(body, JsonOpts));
    }
}