namespace Residencia.Shared.Constants;

/// <summary>
/// Constantes compartidas por API, WPF y (como referencia) la app Flutter.
/// </summary>
public static class AppConstants
{
    public const string AppName = "Sistema de Gestión de Mantenimiento";
    public const string ResidenceName = "Residencia Virgen de las Nieves";

    public const int ApiPort = 9888;
    public const string ApiBaseUrlDev = "http://localhost:9888";
    public const string ApiBaseUrlProd = "https://localhost:9888";

    /// <summary>BD de mantenimiento (fuente de verdad, PC).</summary>
    public const string DatabaseProFileName = "residencia_pro.db";

    /// <summary>BD de PPCL (fuente de verdad, PC).</summary>
    public const string DatabasePpclFileName = "residencia_ppcl.db";

    public const string DataFolderName = "ResidenciaVDN";
    public const string AuthorizationHeader = "Authorization";
}