using System.Security.Cryptography;
using System.Text;
using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Domain.Enums;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace KoreaAuto.Infrastructure.Services;

public class AuthService : IAuthService
{
    private readonly KoreaAutoDbContext _db;
    private readonly IJwtTokenService _jwt;
    private readonly PasswordHasher<User> _hasher = new();

    public AuthService(KoreaAutoDbContext db, IJwtTokenService jwt)
    {
        _db = db;
        _jwt = jwt;
    }

    public async Task<ApiResult<AuthResponseDto>> RegisterAsync(RegisterRequest req, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(req.FullName) || string.IsNullOrWhiteSpace(req.Email) || string.IsNullOrWhiteSpace(req.Password))
            return ApiResult<AuthResponseDto>.Fail("VALIDATION_ERROR", "Full name, email, and password are required.", 400);

        var email = req.Email.Trim().ToLowerInvariant();
        if (!email.Contains('@') || !email.Contains('.'))
            return ApiResult<AuthResponseDto>.Fail("INVALID_EMAIL", "Please provide a valid email address.", 400);

        if (req.Password.Length < 8)
            return ApiResult<AuthResponseDto>.Fail("WEAK_PASSWORD", "Password must be at least 8 characters long.", 400);

        if (await _db.Users.AnyAsync(u => u.Email == email, ct))
            return ApiResult<AuthResponseDto>.Fail("EMAIL_EXISTS", "An account with this email already exists.", 409);

        var user = new User
        {
            FullName = req.FullName.Trim(),
            Email = email,
            PhoneNumber = req.PhoneNumber?.Trim() ?? "",
            Role = UserRole.Customer,
            PreferredLanguage = string.IsNullOrWhiteSpace(req.PreferredLanguage) ? "ar" : req.PreferredLanguage.Trim().ToLowerInvariant(),
            IsActive = true,
            LastLoginAt = DateTime.UtcNow
        };
        user.PasswordHash = _hasher.HashPassword(user, req.Password);

        _db.Users.Add(user);
        _db.AuditLogs.Add(new AuditLog { UserId = user.Id, Action = "UserRegistered", EntityType = "User", EntityId = user.Id.ToString() });
        await _db.SaveChangesAsync(ct);

        var (token, exp) = _jwt.GenerateToken(user);
        return ApiResult<AuthResponseDto>.Ok(new AuthResponseDto { AccessToken = token, ExpiresAt = exp, User = MapUser(user) });
    }

    public async Task<ApiResult<AuthResponseDto>> LoginAsync(LoginRequest req, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(req.Email) || string.IsNullOrWhiteSpace(req.Password))
            return ApiResult<AuthResponseDto>.Fail("VALIDATION_ERROR", "Email and password are required.", 400);

        var email = req.Email.Trim().ToLowerInvariant();
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Email == email, ct);
        if (user == null)
            return ApiResult<AuthResponseDto>.Fail("INVALID_CREDENTIALS", "Invalid email or password.", 401);

        if (!user.IsActive)
            return ApiResult<AuthResponseDto>.Fail("ACCOUNT_DISABLED", "This account has been deactivated. Contact support.", 403);

        var verify = _hasher.VerifyHashedPassword(user, user.PasswordHash, req.Password);
        if (verify == PasswordVerificationResult.Failed)
            return ApiResult<AuthResponseDto>.Fail("INVALID_CREDENTIALS", "Invalid email or password.", 401);

        if (verify == PasswordVerificationResult.SuccessRehashNeeded)
            user.PasswordHash = _hasher.HashPassword(user, req.Password);

        user.LastLoginAt = DateTime.UtcNow;
        await _db.SaveChangesAsync(ct);

        var (token, exp) = _jwt.GenerateToken(user);
        return ApiResult<AuthResponseDto>.Ok(new AuthResponseDto { AccessToken = token, ExpiresAt = exp, User = MapUser(user) });
    }

    public async Task<ApiResult<string>> ForgotPasswordAsync(ForgotPasswordRequest req, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(req.Email))
            return ApiResult<string>.Fail("VALIDATION_ERROR", "Email is required.", 400);

        var email = req.Email.Trim().ToLowerInvariant();
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Email == email, ct);
        if (user != null)
        {
            var rawToken = Convert.ToHexString(RandomNumberGenerator.GetBytes(16));
            user.PasswordResetTokenHash = HashToken(rawToken);
            user.PasswordResetExpiresAt = DateTime.UtcNow.AddMinutes(30);
            await _db.SaveChangesAsync(ct);
            // Note: SMTP email delivery requires configuring mail provider credentials.
            // We do not expose the token in the HTTP response to avoid account takeover.
            return ApiResult<string>.Ok("If an account exists for that email, a password reset code has been generated. Configure SMTP in production or ask an administrator for assistance.");
        }

        return ApiResult<string>.Ok("If an account exists for that email, a password reset code has been generated.");
    }

    public async Task<ApiResult<bool>> ResetPasswordAsync(ResetPasswordRequest req, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(req.Email) || string.IsNullOrWhiteSpace(req.ResetToken) || string.IsNullOrWhiteSpace(req.NewPassword))
            return ApiResult<bool>.Fail("VALIDATION_ERROR", "Email, reset token, and new password are required.", 400);

        if (req.NewPassword.Length < 8)
            return ApiResult<bool>.Fail("WEAK_PASSWORD", "New password must be at least 8 characters long.", 400);

        var email = req.Email.Trim().ToLowerInvariant();
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Email == email, ct);
        if (user == null || string.IsNullOrEmpty(user.PasswordResetTokenHash) || user.PasswordResetExpiresAt < DateTime.UtcNow)
            return ApiResult<bool>.Fail("INVALID_TOKEN", "Reset token is invalid or expired.", 400);

        if (!CryptographicOperations.FixedTimeEquals(
                Encoding.UTF8.GetBytes(user.PasswordResetTokenHash),
                Encoding.UTF8.GetBytes(HashToken(req.ResetToken.Trim()))))
        {
            return ApiResult<bool>.Fail("INVALID_TOKEN", "Reset token is invalid or expired.", 400);
        }

        user.PasswordHash = _hasher.HashPassword(user, req.NewPassword);
        user.PasswordResetTokenHash = null;
        user.PasswordResetExpiresAt = null;
        await _db.SaveChangesAsync(ct);
        return ApiResult<bool>.Ok(true);
    }

    public async Task<ApiResult<UserDto>> GetProfileAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _db.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
        return user == null ? ApiResult<UserDto>.Fail("NOT_FOUND", "User not found.", 404) : ApiResult<UserDto>.Ok(MapUser(user));
    }

    public async Task<ApiResult<UserDto>> UpdateProfileAsync(Guid userId, UpdateProfileRequest req, CancellationToken ct = default)
    {
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null) return ApiResult<UserDto>.Fail("NOT_FOUND", "User not found.", 404);
        if (!string.IsNullOrWhiteSpace(req.FullName)) user.FullName = req.FullName.Trim();
        user.PhoneNumber = req.PhoneNumber?.Trim() ?? "";
        if (!string.IsNullOrWhiteSpace(req.PreferredLanguage) && (req.PreferredLanguage is "ar" or "en"))
            user.PreferredLanguage = req.PreferredLanguage;
        await _db.SaveChangesAsync(ct);
        return ApiResult<UserDto>.Ok(MapUser(user));
    }

    public async Task<ApiResult<bool>> ChangePasswordAsync(Guid userId, ChangePasswordRequest req, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(req.NewPassword) || req.NewPassword.Length < 8)
            return ApiResult<bool>.Fail("WEAK_PASSWORD", "New password must be at least 8 characters.", 400);

        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null) return ApiResult<bool>.Fail("NOT_FOUND", "User not found.", 404);

        if (_hasher.VerifyHashedPassword(user, user.PasswordHash, req.CurrentPassword) == PasswordVerificationResult.Failed)
            return ApiResult<bool>.Fail("INVALID_CREDENTIALS", "Current password is incorrect.", 400);

        user.PasswordHash = _hasher.HashPassword(user, req.NewPassword);
        await _db.SaveChangesAsync(ct);
        return ApiResult<bool>.Ok(true);
    }

    private static string HashToken(string raw) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(raw)));

    public static UserDto MapUser(User u) => new()
    {
        Id = u.Id,
        FullName = u.FullName,
        Email = u.Email,
        PhoneNumber = u.PhoneNumber,
        Role = u.Role.ToString(),
        PreferredLanguage = u.PreferredLanguage,
        IsActive = u.IsActive,
        CreatedAt = u.CreatedAt,
        LastLoginAt = u.LastLoginAt
    };
}
