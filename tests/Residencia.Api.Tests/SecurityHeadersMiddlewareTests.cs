using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.FileProviders;
using Residencia.Api.Middleware;

namespace Residencia.Api.Tests;

public class SecurityHeadersMiddlewareTests
{
    private sealed class FakeEnv : IWebHostEnvironment
    {
        public string EnvironmentName { get; set; } = "Production";
        public string ApplicationName { get; set; } = "Residencia.Api.Tests";
        public string WebRootPath { get; set; } = "";
        public IFileProvider WebRootFileProvider { get; set; } = new NullFileProvider();
        public string ContentRootPath { get; set; } = "";
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
    }

    private static async Task<DefaultHttpContext> InvokeAsync(bool isDev)
    {
        var ctx = new DefaultHttpContext();
        ctx.Response.Body = new MemoryStream();
        var env = new FakeEnv
        {
            EnvironmentName = isDev ? "Development" : "Production"
        };
        var mw = new SecurityHeadersMiddleware(async c =>
        {
            await c.Response.WriteAsync("ok");
        }, env);
        await mw.InvokeAsync(ctx);
        return ctx;
    }

    [Fact]
    public async Task AñadeCabecerasBasicas()
    {
        var ctx = await InvokeAsync(isDev: false);
        Assert.Equal("nosniff", ctx.Response.Headers["X-Content-Type-Options"].ToString());
        Assert.Equal("DENY", ctx.Response.Headers["X-Frame-Options"].ToString());
        Assert.Equal("no-referrer", ctx.Response.Headers["Referrer-Policy"].ToString());
        Assert.False(string.IsNullOrEmpty(
            ctx.Response.Headers["Permissions-Policy"].ToString()));
        Assert.False(string.IsNullOrEmpty(
            ctx.Response.Headers["Content-Security-Policy"].ToString()));
    }

    [Fact]
    public async Task CSP_DevPermiteInline_ProdNo()
    {
        var dev = await InvokeAsync(isDev: true);
        var prod = await InvokeAsync(isDev: false);

        var cspDev = dev.Response.Headers["Content-Security-Policy"].ToString();
        var cspProd = prod.Response.Headers["Content-Security-Policy"].ToString();

        Assert.Contains("unsafe-inline", cspDev);
        Assert.DoesNotContain("unsafe-inline", cspProd);
    }
}