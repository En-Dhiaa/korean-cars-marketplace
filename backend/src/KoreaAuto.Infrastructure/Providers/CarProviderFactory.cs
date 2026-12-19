using KoreaAuto.Application.Common;
using KoreaAuto.Application.Interfaces;

namespace KoreaAuto.Infrastructure.Providers;

public class CarProviderFactory
{
    private readonly IEnumerable<ICarDataProvider> _providers;
    private readonly ISettingsService _settings;

    public CarProviderFactory(IEnumerable<ICarDataProvider> providers, ISettingsService settings)
    {
        _providers = providers;
        _settings = settings;
    }

    public async Task<ICarDataProvider> GetActiveProviderAsync(CancellationToken ct = default)
    {
        var activeName = await _settings.GetValueAsync(SettingKeys.ActiveProvider, EncarApiProvider.Name, ct);
        return _providers.FirstOrDefault(p => p.ProviderName.Equals(activeName, StringComparison.OrdinalIgnoreCase))
               ?? _providers.First();
    }
}
