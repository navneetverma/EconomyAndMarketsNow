# EconomyAndMarketsNow

A SwiftUI app for iOS, macOS and visionOS that shows U.S. stock prices, crypto prices, economic indicators and currency rates, using the [Massive](https://massive.com) REST API.

## Architecture

```
┌──────────────────────────────────────────────────────────────────────────────────────────────────┐
│                        EconomyAndMarketsNowApp  (app target · App.swift)                         │
└──────────────────────────────────────────────────────────────────────────────────────────────────┘
                                                  │
                                                  ▼   launches Main · AppDependencies wires everything
┌─ App  ·  UI layer (SwiftUI + MVVM) ──────────────────────────────────────────────────────────────┐
│ ┌─────────────────────┐ ┌─────────────────────┐ ┌─────────────────────┐ ┌─────────────────────┐  │
│ │         Main        │ │        Shared       │ │     DesignSystem    │ │       MarketUI      │  │
│ └─────────────────────┘ └─────────────────────┘ └─────────────────────┘ └─────────────────────┘  │
│ ┌────────────────┐ ┌────────────────┐ ┌────────────────┐ ┌─────────────────┐ ┌─────────────────┐ │
│ │ FeatureStocks  │ │ FeatureCrypto  │ │ FeatureEconomy │ │ FeatureCurrency │ │ FeatureSettings │ │
│ └────────────────┘ └────────────────┘ └────────────────┘ └─────────────────┘ └─────────────────┘ │
└──────────────────────────────────────────────────────────────────────────────────────────────────┘
                                                  │
                                                  ▼   ViewModels → service protocols → HTTPClient
┌─ MassiveKit  ·  Network layer ───────────────────────────────────────────────────────────────────┐
│ ┌─────────────────────┐ ┌─────────────────────┐ ┌─────────────────────┐ ┌─────────────────────┐  │
│ │    MassiveClient    │ │     MassiveAuth     │ │      MassiveAPI     │ │    MassiveShared    │  │
│ └─────────────────────┘ └─────────────────────┘ └─────────────────────┘ └─────────────────────┘  │
│ URLSession + caching     API key (Keychain)      endpoints + DTOs        Endpoint, errors        │
└──────────────────────────────────────────────────────────────────────────────────────────────────┘
                                                  │
                                                  ▼   HTTPS requests  ·  saved responses  ·  stored key
┌────────────────────────────┐ ┌─ Bedrock  ·  Utilities ───────────────────────────────────────────┐
│                            │ │ ┌─────────────────┐ ┌───────────────────────────┐ ┌───────────┐   │
│      Massive REST API      │ │ │ KeychainStorage │ │ ResponseCache (SwiftData) │ │   Utils   │   │
│      api.massive.com       │ │ └─────────────────┘ └───────────────────────────┘ └───────────┘   │
│     (external service)     │ │                                                                   │
└────────────────────────────┘ └───────────────────────────────────────────────────────────────────┘
```

The app is split into three local Swift packages, each made of several modules. The Xcode app target is a thin shell that only launches `Main`.

| Layer | Module | Role |
|---|---|---|
| **App** | `Main` | Tab bar, settings sheet, and the composition root (`AppDependencies`) that creates every service |
| | `Feature*` | One module per tab or screen: views, ViewModels, service protocol, and live and mock services |
| | `MarketUI` | Watchlist row, quote header and daily closes shared by Stocks and Crypto |
| | `Shared` | Load state, shared views, formatting |
| | `DesignSystem` | Colors, spacing and reusable components (`ChangePill`, `StatRow`, `TrendLineChart`…) |
| **MassiveKit** | `MassiveClient` | `URLSession` client, plus `CachingHTTPClient` (network first, falls back to the last saved response) |
| | `MassiveAPI` | REST endpoint definitions and response models (DTOs) |
| | `MassiveAuth` | API key provider backed by the Keychain |
| | `MassiveShared` | `Endpoint`, `NetworkError` |
| **Bedrock** | `KeychainStorage` · `ResponseCache` · `Utils` | App-independent building blocks: Keychain wrapper, SwiftData response store, date helpers |

**Key ideas**
- **One-way dependencies.** Each layer only uses the one below it. Features never import each other, and lower layers know nothing about the ones above.
- **MVVM with dependency injection.** Each feature defines a service protocol. ViewModels receive the service through their initializer, and only `Main` creates the real network client. Live and mock implementations make previews and tests straightforward.
- **Caching built into the network layer.** `CachingHTTPClient` saves every response and falls back to the last saved one when the network fails, so features don't need to know about caching.

## Features


### Stocks
- A watchlist in the style of Apple's Stocks app: symbol, company name, price and daily change.
- A search bar that filters the list by symbol or company name, and can look up any other ticker.
- A detail screen with the quote, a 30-day price chart, session figures and daily closes.

<img width="660" height="1362" alt="IMG_0891" src="https://github.com/user-attachments/assets/1eb0bcc3-fec1-4c5a-9356-6eeb85fbe83d" />
<img width="660" height="1354" alt="IMG_0890" src="https://github.com/user-attachments/assets/8fac6f8c-2116-4053-943f-c5a9685ecc15" />



### Crypto
- A watchlist of 12 major crypto assets priced in U.S. dollars (Bitcoin, Ethereum, Solana, XRP, Dogecoin and more), with the same layout as Stocks.
- A search bar that filters the list by symbol or name. Type any other symbol, such as `PEPE`, to look it up.
- A detail screen with the price, a 30-day price chart, the day's open, high, low and volume, and daily closes.
- Crypto trades around the clock, so days are UTC calendar days and there are no weekend gaps.
- Low-priced coins show extra decimals (e.g. DOGE at 0.1298).


**Data:** crypto requires a Massive Currencies plan.
- **Currencies Starter or higher:** live prices, loaded for the whole watchlist in one request.
- **Currencies Basic:** prices are the last completed UTC day's close, compared with the day before. They come from Massive's market-wide daily summary, so the whole watchlist still costs only about two requests.

<img width="660" height="1352" alt="IMG_0893" src="https://github.com/user-attachments/assets/c63bf23d-f818-49e5-99f0-cf6f4c50aba8" />
<img width="660" height="1353" alt="IMG_0892" src="https://github.com/user-attachments/assets/d4c8c0d1-53f5-4cb9-8ba8-f1e605c0ae2a" />


### Economic Data
Five Federal Reserve datasets, each with a list of recent observations and a detail screen per observation:
- Treasury Yields
- Inflation (CPI, PCE)
- Inflation Expectations
- Labor Market
- Funding Conditions

<img width="660" height="1353" alt="IMG_0895" src="https://github.com/user-attachments/assets/4a178695-aac9-47e2-ac4f-e198b68fe4ea" />
<img width="660" height="1279" alt="IMG_0894" src="https://github.com/user-attachments/assets/cd94051b-7c0f-403b-a799-b2a14fc30627" />


### Currency
- A currency converter. It saves the latest rate for each pair, so changing the amount needs no new request, and conversions keep working offline using the last saved rate.
- Previous-session quotes for the major currency pairs.

<img width="660" height="1357" alt="IMG_0896" src="https://github.com/user-attachments/assets/cb80fc52-9ddb-4b9d-ae06-3114418023f2" />


### Settings
- Your Massive API key, stored in the Keychain.
- A button to clear saved data.

### Offline and rate-limit friendly
Every successful API response is saved on the device with SwiftData. Each load tries the network first; if it fails because you're offline or over the API limit, the app shows the last saved data instead.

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
