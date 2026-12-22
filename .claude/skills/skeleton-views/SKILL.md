---
name: skeleton-views
description: Create a loading skeleton (placeholder view) for a SwiftUI view in EconomyAndMarketsNow and wire it in, so the screen shows shimmering gray blocks shaped like its real layout while data loads, instead of a spinner. Use when asked to add a skeleton, placeholder or shimmer loading state to a view, e.g. "/skeleton-views Packages/App/Sources/FeatureEconomy/Views/ObservationListView.swift".
---

# Add a skeleton loading state to a view

## Input

**View file** (required), e.g. `Packages/App/Sources/FeatureStocks/Views/StockDetailView.swift`. A bare file name is fine if it's unique; otherwise ask which one. If the file has several views, add the skeleton to the one that loads data, and ask if more than one does.

## Building blocks already in the project (reuse, never duplicate)

| Piece | Where | What it does |
|---|---|---|
| `.skeleton(_ isActive: Bool = true)` | `DesignSystem/Components/Skeleton.swift` | Redacts text/images into gray blocks, adds the shimmer (off under Reduce Motion), disables hit testing, hides the sample values from VoiceOver. Keeps view identity when toggled. |
| `LoadStateView(state, retry:, content:, placeholder:)` | `Shared/LoadStateView.swift` | Shows `placeholder` while `.idle`/`.loading` and announces "Loading" to VoiceOver. `placeholder:` is required. |
| `MarketDetailPlaceholder(name:sessionTitle:)` | `MarketUI/MarketViews.swift` | Ready-made skeleton for a stock/crypto detail screen. |
| `MarketQuoteRow(… isLoading:)` | `MarketUI/MarketViews.swift` | Watchlist row that skeletons its own price and pill. |
| `ChangePill` | `DesignSystem` | Already switches to a light fill when redacted. |

Read `Skeleton.swift` and `LoadStateView.swift` first if anything below seems out of date.

## How the view loads → how to wire the skeleton

Read the view and its view model, then pick the matching case:

1. **Uses `LoadStateView`** → add a `placeholder:` trailing closure that returns the skeleton layout.
2. **Switches on a `LoadState` itself** (`switch state { case .loading: ProgressView() … }`) → replace the loading branch with the skeleton layout. Extract the loaded layout into a small subview taking the value, so the skeleton can reuse it with a sample value (see `ConversionSummary` in `CurrencyRootView.swift`).
3. **Rows shown before their data** (an `isLoading` flag, like the watchlists) → apply `.skeleton(isLoading)` to the parts of each row that are still unknown. Remove any spinner overlay this replaces.
4. **The view doesn't load anything** (it receives its data, like the economy detail views) → stop and say so. It doesn't need a skeleton; the screen that loads the data does.

## Writing the placeholder layout

- **Mirror the loaded layout exactly**: same container (`List`/`Form`/`ScrollView`), same sections, same row structure, same fonts, same component types. The goal is no jump when the real content replaces it.
- **Prefer real components with sample values** over hand-drawn shapes: `MarketQuoteHeader(name:…, price: 100, changePercent: nil)`, `StatRow("Open") { Text(verbatim: "000.00") }`, `ChangeBadge(percent: 0)`. Use a gray block (`RoundedRectangle(cornerRadius: 12).fill(.quaternary).frame(height:)`) only for things that can't be redacted, like charts and images. Match the real height (e.g. `TrendLineChart` is 180 pt plus `Spacing.small` vertical padding).
- **Sample values are sized, not real**: use `Text(verbatim: "000.00")`, `"Dec 00, 2026"`, `"Company Name"`. Use `verbatim:` so they don't enter the string catalog. Pick lengths close to real values so the blocks are the right width.
- **Fixed row counts**: lists use about one screenful (8–12 rows); fixed sets use their real count (e.g. `CurrencyPair.majors`).
- **Apply `.skeleton()` per row, never to a whole `List`/`Form`/`ScrollView`.** On a container, the shimmer mask fades the grouped background and hides the large navigation title.
- **Keep known text real**: section headers, stat titles, symbols and names already on screen stay unredacted. Skeleton only the unknown values, e.g. `StatRow("Open") { Text(verbatim: "000.00").skeleton() }`.
- **Keep independent controls usable**: anything that works without the loading data (e.g. the currency converter) stays live; don't wrap it in `.skeleton()`.
- **Tappable rows**: reproduce the disclosure chevron with `NavigationLink { EmptyView() } label: { … }` and add `.disabled(true)`.
- **Where the placeholder lives**: a `private struct <ViewName>Placeholder: View` in the same file. Put it in a shared module only if two features need it (as `MarketDetailPlaceholder` is). Static sample data goes in a `static let placeholder…` on the view that uses it.
- **Accessibility**: `.skeleton()` already hides the sample values. If the skeleton isn't inside `LoadStateView` (cases 2 and 3), add a "Loading" element for VoiceOver unless the row already sets its own label: `.overlay { Color.clear.accessibilityElement().accessibilityLabel(Text("Loading")) }`. Never let VoiceOver read sample values.

## Rules

- Change only the target view, plus the placeholder you add. Don't touch view models, services or unrelated views.
- Follow the project style: 4-space indentation, `Spacing` constants, `.detailText` for secondary text, doc comments on new types.
- Don't overwrite an existing placeholder without asking. If the view already has a skeleton, report it and offer improvements instead.

## Workflow

1. **Read** the view, its view model's state type, and the components it uses. State which case (1–4) applies and list the placeholder's sections and rows next to the real ones:
   | Real layout | Skeleton |
   |---|---|
   | Header: name, price, badge | `MarketQuoteHeader` with sample values, `.skeleton()` |
   | Chart (180 pt) | gray block, 180 pt |
2. **Write** the placeholder and wire it in.
3. **Add a preview** showing the skeleton, e.g. `#Preview("Loading") { NavigationStack { <ViewName>Placeholder() } }`.
4. **Verify**:
   - `XcodeRefreshCodeIssuesInFile` on the edited file, then `BuildProject` (SwiftLint must stay clean).
   - `RenderPreview` the loading preview and the loaded preview, and compare. Check that the navigation title and list background are intact, the blocks line up with the real content, and no dark solid fills remain.
   - `swift test` in `Packages/App`: nothing should change behaviour.
5. **Report**: which case applied, the files changed, the preview result, and anything left as is and why. Don't commit; the programmer reviews and commits.

## Example

`/skeleton-views Packages/App/Sources/FeatureEconomy/Views/ObservationListView.swift`

The view uses `LoadStateView` (case 1). Add `private struct ObservationListPlaceholder` with 12 rows:
- each row is `NavigationLink { EmptyView() } label: { HStack { date text; Spacer(); value and caption } }`;
- `.skeleton()` is applied to each row's label, and `.disabled(true)` to each link.

Pass it as `placeholder: { ObservationListPlaceholder(monthly: dataset.isMonthly) }`.
