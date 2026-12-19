using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Domain.Enums;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;

namespace KoreaAuto.Api.Controllers;

[Route("api/auth")]
public class AuthController : BaseApiController
{
    private readonly IAuthService _auth;
    private readonly KoreaAutoDbContext _db;
    private readonly IConfiguration _config;
    private readonly IJwtTokenService _jwt;

    public AuthController(IAuthService auth, KoreaAutoDbContext db, IConfiguration config, IJwtTokenService jwt)
    {
        _auth = auth;
        _db = db;
        _config = config;
        _jwt = jwt;
    }

    [HttpPost("register")]
    [EnableRateLimiting("auth")]
    public async Task<IActionResult> Register([FromBody] RegisterRequest req, CancellationToken ct)
        => FromResult(await _auth.RegisterAsync(req, ct));

    [HttpPost("login")]
    [EnableRateLimiting("auth")]
    public async Task<IActionResult> Login([FromBody] LoginRequest req, CancellationToken ct)
        => FromResult(await _auth.LoginAsync(req, ct));

    [HttpPost("forgot-password")]
    [EnableRateLimiting("auth")]
    public async Task<IActionResult> ForgotPassword([FromBody] ForgotPasswordRequest req, CancellationToken ct)
        => FromResult(await _auth.ForgotPasswordAsync(req, ct));

    [HttpPost("reset-password")]
    [EnableRateLimiting("auth")]
    public async Task<IActionResult> ResetPassword([FromBody] ResetPasswordRequest req, CancellationToken ct)
        => FromResult(await _auth.ResetPasswordAsync(req, ct));

    [HttpGet("me")]
    [Authorize]
    public async Task<IActionResult> Me(CancellationToken ct)
        => FromResult(await _auth.GetProfileAsync(GetRequiredUserId(), ct));

    [HttpPut("me")]
    [Authorize]
    public async Task<IActionResult> UpdateProfile([FromBody] UpdateProfileRequest req, CancellationToken ct)
        => FromResult(await _auth.UpdateProfileAsync(GetRequiredUserId(), req, ct));

    [HttpPost("change-password")]
    [Authorize]
    public async Task<IActionResult> ChangePassword([FromBody] ChangePasswordRequest req, CancellationToken ct)
        => FromResult(await _auth.ChangePasswordAsync(GetRequiredUserId(), req, ct));

    /// <summary>
    /// One-time admin creation endpoint active only when zero Admin users exist AND
    /// the caller presents the configured BootstrapSecret header (X-Bootstrap-Secret).
    /// </summary>
    [HttpPost("bootstrap-admin")]
    [EnableRateLimiting("auth")]
    public async Task<IActionResult> BootstrapAdmin([FromBody] RegisterRequest req, [FromHeader(Name = "X-Bootstrap-Secret")] string? secret, CancellationToken ct)
    {
        var expected = _config["Security:BootstrapSecret"];
        if (string.IsNullOrWhiteSpace(expected) || secret != expected)
            return StatusCode(403, new { success = false, errorCode = "FORBIDDEN", message = "Invalid bootstrap secret." });

        if (await _db.Users.AnyAsync(u => u.Role == UserRole.Admin, ct))
            return Conflict(new { success = false, errorCode = "ADMIN_EXISTS", message = "An administrator account already exists." });

        if (string.IsNullOrWhiteSpace(req.Email) || string.IsNullOrWhiteSpace(req.Password) || req.Password.Length < 10)
            return BadRequest(new { success = false, errorCode = "VALIDATION_ERROR", message = "Email and strong password (min 10 chars) required." });

        var email = req.Email.Trim().ToLowerInvariant();
        var hasher = new PasswordHasher<User>();
        var admin = new User
        {
            FullName = string.IsNullOrWhiteSpace(req.FullName) ? "Admin" : req.FullName.Trim(),
            Email = email,
            PhoneNumber = req.PhoneNumber?.Trim() ?? "",
            Role = UserRole.Admin,
            PreferredLanguage = "ar",
            IsActive = true,
            LastLoginAt = DateTime.UtcNow
        };
        admin.PasswordHash = hasher.HashPassword(admin, req.Password);
        _db.Users.Add(admin);
        await _db.SaveChangesAsync(ct);

        var (token, exp) = _jwt.GenerateToken(admin);
        return Ok(ApiResult<AuthResponseDto>.Ok(new AuthResponseDto
        {
            AccessToken = token,
            ExpiresAt = exp,
            User = KoreaAuto.Infrastructure.Services.AuthService.MapUser(admin)
        }));
    }
}
