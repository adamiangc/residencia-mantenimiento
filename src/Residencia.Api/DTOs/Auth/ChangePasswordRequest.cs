namespace Residencia.Api.DTOs.Auth;

public sealed record ChangePasswordRequest(string CurrentPassword, string NewPassword);