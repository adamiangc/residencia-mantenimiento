namespace Residencia.Api.Middleware;

/// <summary>
/// Añade cabeceras de seguridad (PARTE 4.2):
/// X-Content-Type-Options, X-Frame-Options, Referrer-Policy, Permissions-Policy, CSP.
/// CSP es más laxa en Development para permitir Swagger UI (scripts inline).
///
/// Se aplican dos veces: una directamente antes de _next (para que estén en la
/// respuesta en tests unitarios, donde OnStarting no se dispara) y otra vía
/// OnStarting (para recuperarlas si algún middleware intermedio, como
/// ErrorHandlingMiddleware, llama a Response.Clear()).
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
        Apply(ctx);
        ctx.Response.OnStarting(() =>
        {
            Apply(ctx);
            return Task.CompletedTask;
        });

        await _next(ctx);
    }

    private void Apply(HttpContext ctx)
    {
        var h = ctx.Response.Headers;
        h["X-Content-Type-Options"] = "nosniff";
        h["X-Frame-Options"] = "DENY";
        h["Referrer-Policy"] = "no-referrer";
        h["Permissions-Policy"] = "geolocation=(), microphone=(), camera=()";
        h["Content-Security-Policy"] = _env.IsDevelopment()
            ? "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self' data:"
            : "default-src 'self'";
    }
}