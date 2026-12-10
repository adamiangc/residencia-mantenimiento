namespace Residencia.Api.Auth;

public sealed class JwtOptions
{
    public const string SectionName = "Auth:Jwt";
    public string Issuer { get; set; } = "ResidenciaVDN";
    public string Audience { get; set; } = "ResidenciaVDN.Clients";
    public string Secret { get; set; } = "";
    public int ExpirationHours { get; set; } = 12;
}