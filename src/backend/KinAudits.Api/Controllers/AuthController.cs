using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Application.Auth;
using KinAudits.Application.Common;

namespace KinAudits.Api.Controllers;

[ApiController]
[Route("api/auth")]
public sealed class AuthController(IAuthService auth, ICurrentUser me) : ControllerBase
{
    /// <summary>Web portal sign-in (Admins, Operator, Client).</summary>
    [HttpPost("login"), AllowAnonymous]
    public Task<AuthResponse> Login(LoginRequest request, CancellationToken ct) => auth.LoginWebAsync(request, ct);

    /// <summary>Mobile sign-in for surveyors. Replaces legacy MobileService.Login.</summary>
    [HttpPost("mobile/login"), AllowAnonymous]
    public Task<AuthResponse> MobileLogin(MobileLoginRequest request, CancellationToken ct) => auth.LoginMobileAsync(request, ct);

    [HttpPost("refresh"), AllowAnonymous]
    public Task<AuthResponse> Refresh(RefreshRequest request, CancellationToken ct) => auth.RefreshAsync(request.RefreshToken, ct);

    [HttpPost("logout"), AllowAnonymous]
    public async Task<IActionResult> Logout(RefreshRequest request, CancellationToken ct)
    {
        await auth.LogoutAsync(request.RefreshToken, ct);
        return NoContent();
    }

    [HttpGet("me")]
    public Task<AuthUser> Me(CancellationToken ct) => auth.GetProfileAsync(me.UserId, ct);

    [HttpPost("change-password")]
    public async Task<IActionResult> ChangePassword(ChangePasswordRequest request, CancellationToken ct)
    {
        await auth.ChangePasswordAsync(me.UserId, request, ct);
        return NoContent();
    }
}
