using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.Middleware;
using Residencia.Api.Sync;
using Serilog;

var builder = WebApplication.CreateBuilder(args);

// ---------- Serilog ----------
builder.Host.UseSerilog((ctx, _, lc) => lc
    .ReadFrom.Configuration(ctx.Configuration)
    .Enrich.FromLogContext()
    .WriteTo.Console()
    .WriteTo.File(
        "logs/api-.log",
        rollingInterval: RollingInterval.Day,
        retainedFileCountLimit: 14,
        shared: true));

// ---------- Servicios ----------
builder.Services.AddSingleton<IDatabaseService, DatabaseService>();
builder.Services.AddSingleton<ISyncClock, SyncClock>();

builder.Services.AddControllers()
    .AddJsonOptions(o =>
    {
        o.JsonSerializerOptions.PropertyNamingPolicy =
            System.Text.Json.JsonNamingPolicy.CamelCase;
        o.JsonSerializerOptions.DefaultIgnoreCondition =
            System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull;
    });

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(o =>
{
    o.SwaggerDoc("v1", new Microsoft.OpenApi.Models.OpenApiInfo
    {
        Title = "Residencia Virgen de las Nieves — API de mantenimiento",
        Version = "v2.0",
        Description = "API REST del Sistema de Gestión de Mantenimiento."
    });
});

builder.Services.AddCors(o => o.AddDefaultPolicy(p => p
    .WithOrigins("http://localhost:9888", "http://localhost:5173")
    .AllowAnyHeader()
    .AllowAnyMethod()));

builder.Services.AddHealthChecks();

var app = builder.Build();

// ---------- Pipeline ----------
app.UseMiddleware<ErrorHandlingMiddleware>();
app.UseSerilogRequestLogging();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI(c =>
    {
        c.SwaggerEndpoint("/swagger/v1/swagger.json", "Residencia API v1");
        c.RoutePrefix = "swagger";
    });
}
else
{
    app.UseHsts();
    app.UseHttpsRedirection();
}

app.UseCors();
app.MapControllers();
app.MapHealthChecks("/health");

app.MapGet("/", () => Results.Json(new
{
    name = "Residencia API",
    version = "2.0.0",
    status = "ok"
}));

var db = app.Services.GetRequiredService<IDatabaseService>();
app.Logger.LogInformation("API arrancada. Pro={Pro}  Ppcl={Ppcl}", db.ProPath, db.PpclPath);

app.Run();