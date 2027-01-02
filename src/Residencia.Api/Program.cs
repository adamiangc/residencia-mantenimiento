using System.Text;
using System.Threading.RateLimiting;
using FluentValidation;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi;
using Residencia.Api.Auth;
using Residencia.Api.Backups;
using Residencia.Api.Data;
using Residencia.Api.Middleware;
using Residencia.Api.Reports;
using Residencia.Api.Services;
using Residencia.Api.Sync;
using QuestPDF.Infrastructure;
using Residencia.Api.Maintenance;
using Serilog;


QuestPDF.Settings.License = QuestPDF.Infrastructure.LicenseType.Community;
QuestPDF.Settings.UseSystemFonts = true;   // ← asignación, no llamada // ← nueva línea

var builder = WebApplication.CreateBuilder(args);

// Fuerza a Kestrel a escuchar en el puerto 9888
builder.WebHost.UseUrls("http://0.0.0.0:9888");

builder.Host.UseSerilog((ctx, _, lc) => lc
    .ReadFrom.Configuration(ctx.Configuration)
    .Enrich.FromLogContext()
    .WriteTo.Console()
    .WriteTo.File("logs/api-.log",
        rollingInterval: RollingInterval.Day,
        retainedFileCountLimit: 90, shared: true));

builder.Services.Configure<JwtOptions>(builder.Configuration.GetSection(JwtOptions.SectionName));

// --- 3.1 ---
builder.Services.AddSingleton<IDatabaseService, DatabaseService>();
builder.Services.AddSingleton<ISyncClock, SyncClock>();

// --- 3.2 ---
builder.Services.AddScoped<IUsuarioRepository, UsuarioRepository>();
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddSingleton<IJwtTokenService, JwtTokenService>();

// --- 3.3 ---
builder.Services.AddScoped<IUbicacionRepository, UbicacionRepository>();
builder.Services.AddScoped<IMantenimientoRepository, MantenimientoRepository>();
builder.Services.AddScoped<IRecordatorioRepository, RecordatorioRepository>();

// ---------- 3.4 ----------
builder.Services.AddScoped<IRepuestoRepository, RepuestoRepository>();
builder.Services.AddScoped<IProductoRepository, ProductoRepository>();
builder.Services.AddScoped<IContactoRepository, ContactoRepository>();

// ---------- 3.5 ----------
builder.Services.AddScoped<IPuntoMuestreoRepository, PuntoMuestreoRepository>();
builder.Services.AddScoped<INotaRepository, NotaRepository>();

// ---------- 3.7 ----------
builder.Services.AddScoped<ISyncService, SyncService>();
// ---------- 3.7 ----------
builder.Services.AddScoped<ISyncService, SyncService>();
builder.Services.AddScoped<IMaintenanceService, MaintenanceService>();

// ---------- 3.6a ----------
builder.Services.AddScoped<IPpclRepository, PpclRepository>();

// ---------- 3.6b ----------
builder.Services.AddScoped<IReportService, ReportService>();

// ---------- 3.6c ----------
builder.Services.AddScoped<IDashboardService, DashboardService>();
builder.Services.AddScoped<IHistorialRepository, HistorialRepository>();
builder.Services.AddScoped<IAuditService, AuditService>();

builder.Services.AddSingleton<IBackupService, BackupService>();

builder.Services.AddValidatorsFromAssemblyContaining<Program>();

// --- JWT ---
var jwtOptions = builder.Configuration.GetSection(JwtOptions.SectionName).Get<JwtOptions>()
    ?? new JwtOptions();
if (string.IsNullOrWhiteSpace(jwtOptions.Secret) || jwtOptions.Secret.Length < 32)
    throw new InvalidOperationException(
        "Auth:Jwt:Secret no configurado. Ejecuta:\n" +
        "  dotnet user-secrets set \"Auth:Jwt:Secret\" \"<clave>\" --project src/Residencia.Api");

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(o =>
    {
        o.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = jwtOptions.Issuer,
            ValidAudience = jwtOptions.Audience,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtOptions.Secret)),
            ClockSkew = TimeSpan.FromMinutes(1),
        };
    });
builder.Services.AddAuthorization();

// --- Rate limiting ---
builder.Services.AddRateLimiter(o =>
{
    o.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    o.AddPolicy("login", ctx =>
        RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: ctx.Connection.RemoteIpAddress?.ToString() ?? "unknown",
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 5,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
            }));
});

builder.Services.AddControllers().AddJsonOptions(o =>
{
    o.JsonSerializerOptions.PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.CamelCase;
    o.JsonSerializerOptions.DefaultIgnoreCondition =
        System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull;
});
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(o =>
{
    o.SwaggerDoc("v1", new OpenApiInfo
    {
        Title = "Residencia Virgen de las Nieves — API de mantenimiento",
        Version = "v2.0",
        Description = "API REST del Sistema de Gestión de Mantenimiento."
    });
    o.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Description = "Token JWT (sin 'Bearer ').",
        In = ParameterLocation.Header,
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT"
    });
    o.AddSecurityRequirement(document => new OpenApiSecurityRequirement
    {
        [new OpenApiSecuritySchemeReference("Bearer", document)] = new List<string>()
    });
});

builder.Services.AddCors(o => o.AddDefaultPolicy(p => p
    .WithOrigins(
        "http://localhost:9888", "http://127.0.0.1:9888",
        "http://localhost:8080", "http://127.0.0.1:8080",
        "http://localhost:5173", "http://127.0.0.1:5173")
    .AllowAnyHeader().AllowAnyMethod()));
builder.Services.AddHealthChecks();
builder.Services.AddHostedService<WalCheckpointService>();

var app = builder.Build();

app.UseMiddleware<SecurityHeadersMiddleware>();
app.UseSerilogRequestLogging();
app.UseMiddleware<ErrorHandlingMiddleware>();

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
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();
app.MapHealthChecks("/health");
app.MapGet("/", () => Results.Json(new
{
    name = "Residencia API",
    version = "2.0.0",
    status = "ok"
}));

try { await AdminSeeder.SeedAsync(app.Services); }
catch (Exception ex) { app.Logger.LogError(ex, "Error en el seed."); }

var db = app.Services.GetRequiredService<IDatabaseService>();
app.Logger.LogInformation("API arrancada. Pro={Pro}  Ppcl={Ppcl}", db.ProPath, db.PpclPath);

app.Run();