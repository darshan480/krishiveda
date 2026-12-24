# KRISHIVEDA – Live Mandi Price Integration

## Implementation
- `lib/core/services/mandi_price_provider.dart`: `MandiPriceProvider` interface and `DataGovMandiPriceProvider`.

## Behavior
- Designed for the official Indian Government **data.gov.in / AGMARKNET** API (`DATA_GOV_API_KEY` passed via `--dart-define` or `.env.local`).
- When `DATA_GOV_API_KEY` is not configured, `DataGovMandiPriceProvider.fetchPrices()` returns `MandiFetchResult(success: false, requiresApiKey: true, prices: [])` with a clear notice to fall back to local cached records.
- Never scrapes restricted sites or fabricates market prices.
