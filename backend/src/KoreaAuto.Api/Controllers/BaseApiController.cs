using System.Security.Claims;
using KoreaAuto.Application.Common;
using Microsoft.AspNetCore.Mvc;

namespace KoreaAuto.Api.Controllers;

[ApiController]
public abstract class BaseApiController : ControllerBase
{
    protected Guid? TryGetUserId()
    {
        var raw = User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(raw, out var id) ? id : null;
    }

    protected Guid GetRequiredUserId() =>
        TryGetUserId() ?? throw new UnauthorizedAccessException("User ID claim missing.");

    protected bool IsStaffOrAdmin()
    {
        var role = User.FindFirstValue(ClaimTypes.Role);
        return role is "Admin" or "Staff";
    }

    protected IActionResult FromResult<T>(ApiResult<T> result)
    {
        if (result.Success) return Ok(result);
        return StatusCode(result.HttpStatus, new
        {
            success = false,
            errorCode = result.ErrorCode,
            message = result.Message
        });
    }
}
