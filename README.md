# EconomyAndMarketsNow

A SwiftUI app for iOS, macOS and visionOS that shows U.S. stock prices, crypto prices, economic indicators and currency rates, using the [Massive](https://massive.com) REST API.

## Features


### Stocks
- A watchlist in the style of Apple's Stocks app: symbol, company name, price and daily change.
- A search bar that filters the list by symbol or company name, and can look up any other ticker.
- A detail screen with the quote, a 30-day price chart, session figures and daily closes.
<img width="326" height="742" alt="Screenshot 2026-12-17 at 11 27 26 AM" src="https://github.com/user-attachments/assets/3f18d5ca-8a71-4feb-bbc2-561e629cdb1d" />
<img width="341" height="742" alt="Screenshot 2026-12-17 at 11 27 43 AM" src="https://github.com/user-attachments/assets/2c4bdf28-318b-4291-ad23-3d1cc10c90ef" />

### Crypto
- A watchlist of 12 major crypto assets priced in U.S. dollars (Bitcoin, Ethereum, Solana, XRP, Dogecoin and more), with the same layout as Stocks.
- A search bar that filters the list by symbol or name. Type any other symbol, such as `PEPE`, to look it up.
- A detail screen with the price, a 30-day price chart, the day's open, high, low and volume, and daily closes.
- Crypto trades around the clock, so days are UTC calendar days and there are no weekend gaps.
- Low-priced coins show extra decimals (e.g. DOGE at 0.1298).

**Data:** crypto requires a Massive Currencies plan.
- **Currencies Starter or higher:** live prices, loaded for the whole watchlist in one request.
- **Currencies Basic:** prices are the last completed UTC day's close, compared with the day before. They come from Massive's market-wide daily summary, so the whole watchlist still costs only about two requests.

<!-- Add Crypto screenshots here, e.g.
<img width="330" alt="Crypto watchlist" src="…" />
<img width="330" alt="Crypto detail" src="…" />
-->

### Economic Data
Five Federal Reserve datasets, each with a list of recent observations and a detail screen per observation:
- Treasury Yields
- Inflation (CPI, PCE)
- Inflation Expectations
- Labor Market
- Funding Conditions

<img width="343" height="742" alt="Screenshot 2026-12-17 at 11 28 17 AM" src="https://github.com/user-attachments/assets/abf2906a-9421-48f7-9c94-0cfc1dcb57c2" />
<img width="332" height="742" alt="Screenshot 2026-12-17 at 11 28 04 AM" src="https://github.com/user-attachments/assets/cb40847c-84f0-4646-9a7b-a170b5ada3bc" />

### Currency
- A currency converter. It saves the latest rate for each pair, so changing the amount needs no new request, and conversions keep working offline using the last saved rate.
- Previous-session quotes for the major currency pairs.

<img width="338" height="742" alt="Screenshot 2026-12-17 at 11 28 28 AM" src="https://github.com/user-attachments/assets/78a4c4fe-1a2c-40bb-bf13-e39b101af957" />


### Settings
- Your Massive API key, stored in the Keychain.
- A button to clear saved data.

### Offline and rate-limit friendly
API responses are cached on the device with SwiftData. Recent data is reused without making a new request. If a request fails because you're offline or over the API limit, the app shows the last saved data with a note saying when it was saved.

## Architecture

The app uses MVVM and is split into three local Swift packages, each made of several modules. The Xcode app target is a thin shell that only launches `Main`.

```
EconomyAndMarketsNow (app target)
        │
        ▼
App ─────────── UI layer
  Main            Tab bar, settings sheet, and the composition root (AppDependencies)
  Feature*        Stocks, Crypto, Economy, Currency, Settings: one module per feature
  MarketUI        Watchlist row, quote header and daily closes shared by Stocks and Crypto
  Shared          Load state, shared views, formatting
  DesignSystem    Colors, spacing, reusable components (incl. TrendLineChart)
        │
        ▼
MassiveKit ──── Network layer
  MassiveClient   URLSession client and the caching client
  MassiveAPI      REST endpoints and response models
  MassiveAuth     API key storage
  MassiveShared   Endpoint, errors, cache policy
        │
        ▼
Bedrock ─────── App-independent utilities
  KeychainStorage, ResponseCache (SwiftData), Utils
```

**Key ideas**
- **One-way dependencies.** Features never import each other, and lower layers know nothing about the ones above.
- **MVVM with dependency injection.** Each feature defines a service protocol. ViewModels receive the service through their initializer, and only `Main` creates the real network client. Live and mock implementations make previews and tests straightforward.
- **Caching built into the network layer.** `CachingHTTPClient` wraps the network client and applies each endpoint's cache policy, so features don't need to know about caching.

## Requirements
- Xcode 26 or later
- iOS 27, macOS 26 or visionOS 27
- A Massive API key. Free plans work; on them, stock and crypto prices are end-of-day. Crypto needs a Currencies plan.

## Getting started
1. Open `EconomyAndMarketsNow.xcodeproj` and run the **EconomyAndMarketsNow** scheme.
2. On first launch, paste your Massive API key into the Settings sheet.

## Tests
Each package has its own Swift Testing suite. Run it from Xcode, or from the package's folder:

```sh
cd Packages/App && swift test
```
