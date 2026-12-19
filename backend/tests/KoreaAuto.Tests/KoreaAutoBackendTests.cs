using System.Net;
using System.Text;
using System.Text.Json;
using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Enums;
using KoreaAuto.Infrastructure.Persistence;
using KoreaAuto.Infrastructure.Providers;
using KoreaAuto.Infrastructure.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace KoreaAuto.Tests;

public class KoreaAutoBackendTests
{
    private static KoreaAutoDbContext CreateInMemorySqliteDb(out Microsoft.Data.Sqlite.SqliteConnection conn)
    {
        conn = new Microsoft.Data.Sqlite.SqliteConnection("Data Source=:memory:");
        conn.Open();
        var opts = new DbContextOptionsBuilder<KoreaAutoDbContext>().UseSqlite(conn).Options;
        var db = new KoreaAutoDbContext(opts);
        db.Database.EnsureCreated();
        return db;
    }

    private static IConfiguration CreateConfig(Dictionary<string, string?>? extra = null)
    {
        var dict = new Dictionary<string, string?>
        {
            ["Jwt:Secret"] = "TEST_ONLY_JWT_SECRET_KEY_THAT_IS_OVER_32_CHARS_LONG!",
            ["Jwt:Issuer"] = "KoreaAuto.Test",
            ["Jwt:Audience"] = "KoreaAuto.TestClients"
        };
        if (extra != null)
            foreach (var kv in extra) dict[kv.Key] = kv.Value;
        return new ConfigurationBuilder().AddInMemoryCollection(dict).Build();
    }

    [Fact]
    public void EncarApiProvider_MapSummary_ParsesUnitsCorrectly()
    {
        // Per encar-api.com docs: Price is in units of 10,000 KRW; Year is YYYYMM; FormYear is plain year; Photo is relative
        var json = """
        {
          "Id": "42746703",
          "Manufacturer": "벤츠",
          "Model": "E-클래스 W213",
          "Badge": "E250 AMG Line",
          "FuelType": "가솔린",
          "Price": 3600,
          "Year": "202302",
          "FormYear": "2023",
          "Mileage": 41024,
          "Photo": "/carpicture06/pic4274/42746703_",
          "OfficeCityState": "Daegu",
          "powerPs": 211,
          "powerKw": 155,
          "en": {
            "manufacturer": "Mercedes-Benz",
            "modelGroup": "E-Class",
            "model": "E-Class",
            "badge": "E250 AMG Line",
            "fuelType": "Gasoline"
          },
          "priceDrop": {
            "previousPrice": 3850,
            "droppedAt": "2026-12-10T12:00:00Z"
          }
        }
        """;
        using var doc = JsonDocument.Parse(json);
        var mapped = EncarApiProvider.MapSummary(doc.RootElement, 0.00072m, 0.00067m, 530m);

        Assert.NotNull(mapped);
        Assert.Equal("42746703", mapped!.Id);
        Assert.Equal("Mercedes-Benz", mapped.Brand);
        Assert.Equal("Gasoline", mapped.FuelType);
        Assert.Equal(36_000_000L, mapped.PriceKrw);
        Assert.Equal(2023, mapped.Year);
        Assert.Equal("202302", mapped.YearMonthRaw);
        Assert.Equal(41024, mapped.MileageKm);
        Assert.Equal("https://ci.encar.com/carpicture06/pic4274/42746703_001.jpg", mapped.ThumbnailUrl);
        Assert.NotNull(mapped.PriceDrop);
        Assert.Equal(38_500_000L, mapped.PriceDrop!.PreviousPriceKrw);
    }

    [Fact]
    public void EncarApiProvider_MapDetail_ParsesLiveRealSchema()
    {
        var json = """
        {
          "Id": "43147978",
          "Manufacturer": "현대",
          "Model": "아이오닉5",
          "Price": 2830,
          "Year": 202108,
          "FormYear": "2022",
          "Mileage": 41583,
          "available": true,
          "postedAt": "2026-11-13T05:50:09.000Z",
          "Photos": [
            {"location": "/carpicture04/pic4314/43147978_001.jpg"},
            {"location": "/carpicture04/pic4314/43147978_001.jpg"},
            {"location": "/carpicture04/pic4314/43147978_003.jpg"}
          ],
          "details": {"seats": 5, "vin": "KMHKN81AFNU025279"},
          "options": [
            {"code": "001", "nameEn": "Anti-lock brakes (ABS)"},
            {"code": "005", "nameEn": "Navigation system"}
          ],
          "inspection": {"accident": false, "simpleRepair": false},
          "history": {"ownAccidents": 0, "otherAccidents": 1, "ownerChanges": 1, "usedAsRental": true},
          "en": {
            "manufacturer": "Hyundai",
            "model": "Ioniq 5",
            "badge": "Long Range",
            "badgeDetail": "Exclusive",
            "title": "Hyundai Ioniq 5 Long Range Exclusive",
            "fuelType": "Electric",
            "color": "White",
            "transmission": "Automatic",
            "body": "Compact",
            "seatColor": "Black",
            "region": "Busan",
            "sellType": "Sale"
          }
        }
        """;
        using var doc = JsonDocument.Parse(json);
        var d = EncarApiProvider.MapDetail(doc.RootElement, 0.00072m, 0.00067m, 530m, "43147978");

        Assert.Equal("Hyundai Ioniq 5 Long Range Exclusive", d.Title);
        Assert.Equal(28_300_000L, d.PriceKrw);
        Assert.Equal(2, d.Photos.Count); // deduplicated!
        Assert.Equal(5, d.Seats);
        Assert.Equal("White", d.Color);
        Assert.Equal("Automatic", d.Transmission);
        Assert.Equal("Busan", d.Region);
        Assert.Equal("Black", d.InteriorColor);
        Assert.Equal("KMHKN81AFNU025279", d.Vin);
        Assert.Equal(2, d.Options.Count);
        Assert.Contains("Navigation system", d.Options);
        Assert.True(d.AccidentFree);
        Assert.NotNull(d.Inspection);
        Assert.Equal(1, d.Inspection!.AccidentsCount);
        Assert.Equal(1, d.Inspection.OwnerChanges);
        Assert.Contains("rental", d.Inspection.Summary!);
    }

    [Fact]
    public void EncarApiProvider_BuildSearchQueryString_MapsAllFilters()
    {
        var qs = EncarApiProvider.BuildSearchQueryString(new CarSearchQuery
        {
            Manufacturer = "Kia",
            Model = "Sorento",
            Fuel = "petrol",
            Transmission = "Automatic",
            YearFrom = 2020,
            YearTo = 2025,
            MileageTo = 80000,
            PriceToEur = 25000,
            Sort = "priceAsc",
            Page = 1,
            Count = 50
        });

        Assert.Contains("manufacturer=Kia", qs);
        Assert.Contains("fuel=gasoline", qs);
        Assert.Contains("transmission=automatic", qs);
        Assert.Contains("yearFrom=2020", qs);
        Assert.Contains("priceTo=25000", qs);
        Assert.Contains("sort=priceAsc", qs);
        Assert.Contains("page=1", qs);
        Assert.Contains("count=50", qs);
    }

    [Fact]
    public async Task EncarApiProvider_WithoutApiKey_ReturnsHonest503()
    {
        using var db = CreateInMemorySqliteDb(out var conn);
        using var _ = conn;
        var cfg = CreateConfig();
        await DbSeeder.SeedAsync(db, cfg, NullLogger.Instance);
        var settings = new SettingsService(db, cfg);
        var http = new HttpClient(new StubHandler((_, _) => Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK))));
        var provider = new EncarApiProvider(http, settings, cfg, db, NullLogger<EncarApiProvider>.Instance);

        var res = await provider.SearchCarsAsync(new CarSearchQuery());
        Assert.False(res.Success);
        Assert.Equal(503, res.HttpStatus);
        Assert.Equal("API_KEY_NOT_CONFIGURED", res.ErrorCode);
    }

    [Fact]
    public async Task EncarApiProvider_Handles404SoldOrRemoved_AndRateLimitHeaders()
    {
        using var db = CreateInMemorySqliteDb(out var conn);
        using var _ = conn;
        var cfg = CreateConfig(new() { ["CarProvider:EncarApiKey"] = "unit_test_key" });
        await DbSeeder.SeedAsync(db, cfg, NullLogger.Instance);
        var settings = new SettingsService(db, cfg);
        var http = new HttpClient(new StubHandler((req, _) =>
        {
            Assert.Equal("unit_test_key", req.Headers.GetValues("x-api-key").Single());
            var r = new HttpResponseMessage(HttpStatusCode.NotFound)
            {
                Content = new StringContent("""{"error":"SOLD_OR_REMOVED"}""", Encoding.UTF8, "application/json")
            };
            r.Headers.TryAddWithoutValidation("X-RateLimit-Limit", "100");
            r.Headers.TryAddWithoutValidation("X-RateLimit-Remaining", "97");
            return Task.FromResult(r);
        }));

        var provider = new EncarApiProvider(http, settings, cfg, db, NullLogger<EncarApiProvider>.Instance);
        var res = await provider.GetCarByIdAsync("99999999");

        Assert.False(res.Success);
        Assert.Equal(404, res.HttpStatus);
        Assert.Equal("SOLD_OR_REMOVED", res.ErrorCode);

        var log = await db.ProviderQuotaLogs.SingleAsync();
        Assert.Equal(97, log.RateLimitRemaining);
        Assert.Equal(100, log.RateLimitLimit);
    }

    [Fact]
    public async Task AuthService_RegisterLoginAndRejectDuplicate()
    {
        using var db = CreateInMemorySqliteDb(out var conn);
        using var _ = conn;
        var cfg = CreateConfig();
        var auth = new AuthService(db, new JwtTokenService(cfg));

        var reg = await auth.RegisterAsync(new RegisterRequest("Ahmed Ali", "ahmed@example.com", "967770000000", "StrongPass123!"));
        Assert.True(reg.Success);
        Assert.NotEmpty(reg.Data!.AccessToken);
        Assert.Equal("Customer", reg.Data.User.Role);

        var dup = await auth.RegisterAsync(new RegisterRequest("Ahmed 2", "ahmed@example.com", "967770000001", "StrongPass123!"));
        Assert.False(dup.Success);
        Assert.Equal(409, dup.HttpStatus);

        var bad = await auth.LoginAsync(new LoginRequest("ahmed@example.com", "WrongPass!"));
        Assert.False(bad.Success);
        Assert.Equal(401, bad.HttpStatus);

        var ok = await auth.LoginAsync(new LoginRequest("ahmed@example.com", "StrongPass123!"));
        Assert.True(ok.Success);
    }

    [Fact]
    public async Task ChatService_PersistsMessages_AndEnforcesOwnership()
    {
        using var db = CreateInMemorySqliteDb(out var conn);
        using var _ = conn;
        var cfg = CreateConfig();
        var auth = new AuthService(db, new JwtTokenService(cfg));
        var chat = new ChatService(db);

        var u1 = (await auth.RegisterAsync(new RegisterRequest("Customer 1", "c1@example.com", "", "Password123!"))).Data!.User;
        var u2 = (await auth.RegisterAsync(new RegisterRequest("Customer 2", "c2@example.com", "", "Password123!"))).Data!.User;

        var conv = (await chat.CreateOrGetConversationAsync(u1.Id, new CreateConversationRequest
        {
            ExternalCarId = "42746703",
            CarTitle = "Hyundai Sonata 2022",
            InitialMessage = "السلام عليكم"
        })).Data!;

        Assert.Equal(1, conv.UnreadByStaffCount);

        var forbidden = await chat.GetMessagesAsync(conv.Id, u2.Id, isStaffOrAdmin: false);
        Assert.False(forbidden.Success);
        Assert.Equal(403, forbidden.HttpStatus);

        var allowed = await chat.GetMessagesAsync(conv.Id, u1.Id, isStaffOrAdmin: false);
        Assert.True(allowed.Success);
        Assert.Single(allowed.Data!);
    }

    [Fact]
    public void WhatsAppMessageBuilder_GeneratesExactRequiredTemplate()
    {
        var msg = WhatsAppMessageBuilder.BuildCarInquiryMessage(
            "Hyundai Sonata 2.0", "Hyundai", "Sonata", 2022, "$15,500", "42746703", "https://fem.encar.com/cars/detail/42746703");
        Assert.Contains("السلام عليكم، أرغب بالاستفسار عن السيارة التالية:", msg);
        Assert.Contains("Vehicle: Hyundai Sonata 2.0", msg);
        Assert.Contains("Listing ID: 42746703", msg);
        Assert.Contains("أرجو تزويدي بالتفاصيل وتكلفة استيراد السيارة إلى اليمن.", msg);

        var url = WhatsAppMessageBuilder.BuildWhatsAppUrl("+967 770 123 456", msg);
        Assert.StartsWith("https://wa.me/967770123456?text=", url);
    }

    private sealed class StubHandler : HttpMessageHandler
    {
        private readonly Func<HttpRequestMessage, CancellationToken, Task<HttpResponseMessage>> _fn;
        public StubHandler(Func<HttpRequestMessage, CancellationToken, Task<HttpResponseMessage>> fn) => _fn = fn;
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken) => _fn(request, cancellationToken);
    }
}
