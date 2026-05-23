# ETradeTrader

A SwiftUI iOS app that connects to E\*Trade via OAuth 1.0a to:

- list your accounts and current positions (with last-trade prices),
- preview and place **limit sell** orders, and
- show the order confirmation with order ID, quantity, price, and any
  E\*Trade-returned messages.

The API environment (sandbox vs production) is toggled at runtime in
Settings, and OAuth credentials are stored in the iOS Keychain.

## Project layout

```
ETradeTrader/
├── ETradeTrader/
│   ├── ETradeTraderApp.swift           # @main entry
│   ├── Info.plist                      # reads ETRADE_* keys from xcconfig
│   ├── Models/                         # Account, Position, Quote, Order, OAuthToken
│   ├── Networking/                     # ETradeClient + OAuth1Signer + APIEnvironment
│   ├── Storage/                        # KeychainStore + AppSettings
│   ├── Auth/                           # ETradeSession (app-wide state)
│   ├── ViewModels/                     # Accounts / Portfolio / SellOrder
│   ├── Views/                          # Login, Tabs, Accounts, Portfolio, SellOrder, Settings
│   └── Assets.xcassets/
├── Config.xcconfig                     # API credentials (gitignored override via Config.local.xcconfig)
└── project.yml                         # XcodeGen spec — generate the .xcodeproj from this
```

## Building

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`.
2. From the repo root: `xcodegen generate` — this produces `ETradeTrader.xcodeproj`.
3. Open the project in Xcode 15+ and run on an iOS 17 device or simulator.

## Configuring E\*Trade credentials

You need a developer account at <https://developer.etrade.com/> with a
sandbox consumer key/secret (and a production key/secret if you plan to use
the live API). Two ways to supply them:

- **At build time** — copy `Config.xcconfig` to `Config.local.xcconfig`,
  fill in your keys, and add `#include "Config.local.xcconfig"` at the top
  of `Config.xcconfig`. `Config.local.xcconfig` is gitignored.
- **At runtime** — leave xcconfig blank and enter your keys in the app's
  Settings screen. They're written to the iOS Keychain.

## Sign-in flow

E\*Trade uses three-legged OAuth 1.0a:

1. The app calls `GET /oauth/request_token` and gets a temporary token.
2. The user taps **Open E\*Trade authorize page**, which opens
   `https://us.etrade.com/e/t/etws/authorize?key={consumerKey}&token={requestToken}`
   in Safari.
3. After logging in and accepting, E\*Trade shows a 5-character verifier
   code. The user pastes it back into the app.
4. The app calls `GET /oauth/access_token` with the verifier and gets the
   long-lived access token, which is stored in the Keychain.

Access tokens expire at midnight US Eastern, or become inactive after 2
hours of no use. `ETradeClient.renewAccessToken` is exposed for inactivity
recovery; if the token is fully expired, sign in again.

## Limit sell flow

1. From an account, tap a position.
2. Adjust **Quantity**, **Limit price**, and **Duration** (Good for Day,
   GTC, IOC, FOK).
3. Tap **Preview sell order** — the app calls
   `POST /v1/accounts/{accountIdKey}/orders/preview` and displays estimated
   commission, estimated total credit, and any preview messages from
   E\*Trade.
4. Tap **Place order** to call `POST /v1/accounts/{accountIdKey}/orders/place`
   with the preview ID. The confirmation screen shows the order ID, fill
   details, and any returned messages.

## Caveats

- This app does not stream live quotes; positions show last trade as of
  the last refresh. Pull-to-refresh on the portfolio reloads.
- Only limit orders are implemented (per project scope).
- The OAuth flow uses the `oob` (out-of-band) callback mode and asks the
  user to paste the verifier. If you'd rather use a custom URL scheme
  callback, register one with E\*Trade and replace `.callback("oob")` in
  `ETradeClient.fetchRequestToken`.
