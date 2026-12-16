namespace Residencia.Api.Middleware;

/// <summary>
/// Añade cabeceras de seguridad (PARTE 4.2):
/// X-Content-Type-Options, X-Frame-Options, Referrer-Policy, Permissions-Policy, CSP.
/// CSP es más laxa en Development para permitir Swagger UI (scripts inline).
/// </summary>
public sealed class SecurityHeadersMiddleware
{
    private readonly RequestDelegate _next;
    private readonly IWebHostEnvironment _env;

    public SecurityHeadersMiddleware(RequestDelegate next, IWebHostEnvironment env)
    {
        _next = next;
        _env = env;
    }

    public async Task InvokeAsync(HttpContext ctx)
    {
        // OnStarting: garantiza que las cabeceras se añaden aunque otro middleware
        // llame a Response.Clear() (p.ej. ErrorHandlingMiddleware en una excepción).
        ctx.Response.OnStarting(() =>
        {
            var h = ctx.Response.Headers;
            h["X-Content-Type-Options"] = "nosniff";
            h["X-Frame-Options"] = "DENY";
            h["Referrer-Policy"] = "no-referrer";
            h["Permissions-Policy"] = "geolocation=(), microphone=(), camera=()";
            h["Content-Security-Policy"] = _env.IsDevelopment()
                ? "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self' data:"
                : "default-src 'self'";
            return Task.CompletedTask;
        });

        await _next(ctx);
    }
}