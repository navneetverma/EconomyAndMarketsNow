---
name: wcag-accessibility
description: Make a SwiftUI view in EconomyAndMarketsNow accessible to WCAG 2.2 Level AA — VoiceOver labels/values/traits, Dynamic Type, contrast, color independence, touch targets, focus order, motion and status announcements. Use when asked to add accessibility to a view, audit a screen against WCAG, or fix VoiceOver, Dynamic Type or contrast issues.
---

# WCAG 2.2 AA accessibility for SwiftUI views

Apply this to one view (or a feature's views) at a time. Goal: the view meets **WCAG 2.2 Level AA** as applied to native apps (WCAG2ICT), using Apple's accessibility APIs. Don't change behavior or layout beyond what a criterion requires.

## Workflow

1. **Read the view and everything it renders** — including DesignSystem / MarketUI / Shared components it uses (`Packages/App/Sources/...`). Fix shared components at the source rather than patching every call site.
2. **Audit** against the checklist below. List each finding as *criterion → element → problem → fix*.
3. **Fix** with the patterns below. Prefer semantic SwiftUI (Button, Toggle, Label, LabeledContent, Section headers) over modifiers — they come with correct roles for free.
4. **Verify** (see *Verification*). Report what was fixed, what was already compliant, and anything that needs a human check (e.g. real VoiceOver pass).

## Checklist (WCAG 2.2 AA → SwiftUI)

### Perceivable
| WCAG | Check | SwiftUI |
|---|---|---|
| 1.1.1 Non-text content | Every meaningful image/icon/chart has a text alternative; decorative ones are hidden | `.accessibilityLabel(_:)`; `Image(decorative:)` or `.accessibilityHidden(true)`; `Label` for icon+text |
| 1.3.1 Info & relationships | Headings, groups, label/value pairs are exposed as such | Section headers, `.accessibilityAddTraits(.isHeader)` / `.accessibilityHeading(_:)`, `LabeledContent`/`StatRow`, `.accessibilityElement(children: .combine)` for rows |
| 1.3.2 Meaningful sequence | VoiceOver reading order matches visual order | `.accessibilitySortPriority(_:)` only when layout order differs |
| 1.3.4 Orientation | Works in portrait and landscape | Don't lock orientation; no fixed screen-size frames |
| 1.3.5 Input purpose | Inputs declare their purpose | `.textContentType(_:)`, `.keyboardType(_:)` |
| 1.4.1 Use of color | Color is never the only signal | Up/down also shown by sign (`+1.2%` / `-1.2%`) or symbol; state also in label/value |
| 1.4.3 Contrast (text) | ≥ 4.5:1 normal text, ≥ 3:1 large (≥ 18pt, or 14pt bold) | Use `.primary` and `.detailText` (opaque, see `Theme.swift`); avoid `.secondary`/`.tertiary` on grouped backgrounds; white text on `MarketColor` pills must stay ≥ 4.5:1 |
| 1.4.4 Resize text | Text scales to 200% without loss | Text styles (`.body`, `.headline`…), never fixed `.system(size:)` without `relativeTo:`; `@ScaledMetric` for spacing/icon sizes |
| 1.4.10 Reflow | No clipping/truncation at accessibility sizes | `ViewThatFits`, or switch `HStack`→`VStack` when `dynamicTypeSize.isAccessibilitySize`; avoid `.lineLimit(1)` on essential text (or pair with `.accessibilityShowsLargeContentViewer()` for bars/tabs) |
| 1.4.11 Non-text contrast | Controls, focus indicators, chart lines ≥ 3:1 against background | Check pill/badge backgrounds, chart line colors, borders |
| 1.4.12 Text spacing | No fixed heights that clip text | Avoid fixed `.frame(height:)` around text |

### Operable
| WCAG | Check | SwiftUI |
|---|---|---|
| 2.1.1 Keyboard | Everything reachable with Full Keyboard Access / macOS keyboard | Use real `Button`/`NavigationLink`; custom tap targets → `Button`, not `.onTapGesture` |
| 2.2.2 Pause, stop, hide | Auto-moving content can be stopped | Respect `@Environment(\.accessibilityReduceMotion)` |
| 2.3.1 Flashes | Nothing flashes > 3×/s | — |
| 2.4.3 Focus order | Logical focus order | Default order; `@AccessibilityFocusState` to move focus after sheets/errors |
| 2.4.6 Headings & labels | Headings/labels describe purpose | Clear section headers, button titles ("Try Again", not "OK") |
| 2.4.7 Focus visible | Keyboard focus visible | Don't remove focus effects |
| 2.5.1 Pointer gestures | Multi-finger/path gestures have a single-tap alternative | Swipe actions also available via context menu or button |
| 2.5.3 Label in name | Spoken label starts with / contains visible text | Don't replace a visible "Convert" with an unrelated label; add `.accessibilityInputLabels` for Voice Control synonyms |
| 2.5.7 Dragging (2.2) | Drag actions have a non-drag alternative | e.g. reorder via buttons/edit mode too |
| 2.5.8 Target size (2.2) | ≥ 24×24 pt (Apple HIG: **44×44 pt** — use this) | `.frame(minWidth: 44, minHeight: 44)` + `.contentShape(.rect)` for icon-only buttons |

### Understandable
| WCAG | Check | SwiftUI |
|---|---|---|
| 3.2.1/3.2.2 Predictable | Focus/input never triggers unexpected navigation | Navigate only on explicit actions |
| 3.3.1 Error identification | Errors described in text | `ErrorStateView` / message text, not just red color |
| 3.3.2 Labels or instructions | Inputs have visible labels/prompts | `TextField("Amount", …)`, `Picker` titles, footers for rules |

### Robust
| WCAG | Check | SwiftUI |
|---|---|---|
| 4.1.2 Name, role, value | Each control exposes name, role (trait), value/state | `.accessibilityLabel`, `.accessibilityValue`, `.accessibilityAddTraits(.isButton / .isSelected / .isHeader)`; custom controls → `.accessibilityRepresentation { Toggle(...) }` or `.accessibilityAdjustableAction` |
| 4.1.3 Status messages | Async results/errors announced without moving focus | `AccessibilityNotification.Announcement("…").post()` after load failure, conversion result, saved-data fallback |

## Project patterns

- **Rows with several values** (e.g. `MarketQuoteRow`, list rows with a headline value): combine into one element and give a natural sentence:
  ```swift
  .accessibilityElement(children: .ignore)
  .accessibilityLabel(Text("\(symbol), \(name)"))
  .accessibilityValue(Text("\(price), \(changeDescription)"))
  ```
  where `changeDescription` is words, e.g. "up 1.18 percent" / "down 0.42 percent" / "unchanged" — never just the color.
- **Change indicators** (`ChangePill`, `ChangeBadge`): visible text already carries the sign; add `.accessibilityLabel` with "up/down … percent" so VoiceOver doesn't read "minus" oddly, and keep white-on-color contrast ≥ 4.5:1 (darken `MarketColor.up/down` for text if needed, check with `colorSchemeContrast == .increased`).
- **Charts** (`TrendLineChart`): keep the summary label/value, and add an audio-graph/data-table description with `.accessibilityChartDescriptor(_:)` (an `AXChartDescriptorRepresentable`) listing date → value.
- **Missing values** ("—"): label as "Not reported" (see `MetricRow`).
- **Prices / percents / dates**: format with `FormatStyle`s so VoiceOver reads them correctly; for UTC calendar days keep formatting to a `String` first (see `EconomyFormatting.swift`).
- **Loading / errors**: `LoadingView` should have `.accessibilityLabel("Loading")`; announce failures with `AccessibilityNotification.Announcement`.
- **Icon-only toolbar buttons** (settings gear): use `Button("Settings", systemImage:)` so the title is the label; ensure 44×44 pt.
- **Strings**: all labels are user-facing — use `LocalizedStringKey` / `String(localized:)`, never `verbatim:` for words.

## Verification

1. `XcodeRefreshCodeIssuesInFile` on each edited file; `BuildProject` (SwiftLint must stay clean).
2. `RenderPreview` the view with variants:
   - `"Dynamic Type": "AX 5"` (and `"XXX Large"`) — no clipping/overlap (1.4.4, 1.4.10)
   - `"Color Scheme": "Dark Appearance"` and `"Contrast": "Increased Contrast"` — text and pills readable (1.4.3, 1.4.11)
   - `"Orientation": "Landscape Left"` (1.3.4)
3. Contrast: compute ratios for any custom color pair (foreground vs background, light and dark) and report them; must be ≥ 4.5:1 (text) / ≥ 3:1 (large text, non-text).
4. Ask the user to do a manual pass with **Accessibility Inspector** (Xcode ▸ Open Developer Tool) and **VoiceOver** on a device or simulator — automated checks can't confirm spoken order and phrasing.

For deeper single-topic audits, the Xcode skills `accessibility-voiceover-specialist`, `accessibility-dynamic-type-specialist` and `accessibility-sufficient-contrast-specialist` can be used alongside this one.
