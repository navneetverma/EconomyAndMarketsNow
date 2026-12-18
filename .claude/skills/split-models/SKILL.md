---
name: split-models
description: Split a Swift file that contains several related models into separate files — one file per model, named after the model — inside a folder the programmer names. Use when asked to split, break up or separate models/types from one file into individual files or into a folder, e.g. "/split-models Packages/App/Sources/FeatureCurrency/Models/CurrencyModels.swift Currency".
---

# Split models into one file per model

## Inputs (both required)

1. **Source file** — the Swift file that holds several related models, e.g. `Packages/App/Sources/FeatureEconomy/Models/EconomyModels.swift`. A bare file name is fine if it's unique in the project; otherwise ask which one.
2. **Folder name** — where the split files go, e.g. `Economy`.
   - A plain name (`Economy`, `Folder Name`) → a folder **next to the source file** (same directory).
   - A path containing `/` → that path, relative to the project root.
   - Names may contain spaces; keep them exactly as given.

If either input is missing, ask for it before doing anything. Arguments arrive as `<source file> <folder name>`; if the folder name has spaces and wasn't quoted, treat everything after the first argument as the folder name.

## What counts as a "model"

Every **top-level type declaration** in the source file: `struct`, `class`, `enum`, `actor`, `protocol` (including ones prefixed with attributes or modifiers such as `@Model`, `@Observable`, `public`, `nonisolated`, `final`).

Each model's file is named exactly after the model: `struct YieldCurve` → `YieldCurve.swift`.

## What moves with each model

- Its **doc comments, attributes and `// MARK:` line** directly above it.
- Its **nested types** (they stay inside the parent; never split nested types out).
- Every **`extension ModelName`** in the source file (conformances, helpers, sample data) → appended to that model's file, in the original order.
- **Extensions on other types that exist only for this model** (e.g. `extension Array where Element == PriceBar`) → the file of the model they're about. If one serves several models, give it its own file named `<ExtendedType>+<Folder>.swift` (e.g. `Array+Market.swift`).
- **Top-level `typealias`** → the file of the model it aliases if that model is in this source file; otherwise its own file named after the alias.
- **`private` / `fileprivate` helpers** (functions, constants) used by exactly one model → move with that model, unchanged. If used by **several** models, they can no longer be file-private: move them to `<Folder>+Helpers.swift`, widen the access to `internal` (never `public`), and list this change in the report.
- Top-level **free functions or globals that aren't tied to one model** stay in the source file.

## Rules

- **Copy code verbatim.** Don't rename, reformat, reorder members or "improve" anything — this is a move, not a refactor. The only allowed edit is the access widening described above.
- **Imports**: give each new file only the imports its code needs (always keep `Foundation` if the type uses any Foundation type; keep `SwiftUI`, `SwiftData`, `Charts`, module imports etc. only where referenced). When unsure, keep the import — an unused import is harmless, a missing one breaks the build.
- **File header**: use the project's Xcode-style header. Copy the source file's `Created by …` line (author and date) and set the file name and module:
  ```swift
  //
  //  YieldCurve.swift
  //  FeatureEconomy
  //
  //  Created by Navneet Verma on 12/10/26.
  //
  ```
  The module is the target folder name under `Sources/` or `Tests/` (e.g. `Packages/App/Sources/FeatureEconomy/...` → `FeatureEconomy`).
- **Don't overwrite**: if `<Folder>/<Model>.swift` already exists, stop and ask.
- **Single model?** If the file contains only one model, say so and ask whether to just move/rename it instead.

## Workflow

1. **Read** the source file fully. List the plan before writing:
   | Model | → File | Also moves |
   |---|---|---|
   | `YieldPoint` | `Economy/YieldPoint.swift` | — |
   | `YieldCurve` | `Economy/YieldCurve.swift` | `extension YieldCurve` (sample) |
2. **Create the folder** (Write creates intermediate folders) and **write each new file**.
3. **Update the source file**:
   - Nothing left (only imports/header) → delete it. If it's tracked by git, use `git rm`; otherwise delete the file.
   - Leftover free functions/globals → keep the file with just those (and the imports they need), and mention it.
4. **Project membership**:
   - **Swift packages** (`Packages/*/Sources/...`) and the app target's synchronized folders pick up new files automatically — nothing to do.
   - A target that uses classic Xcode groups → add/move the files with the Xcode tools (`XcodeWrite` / `XcodeMV` / `XcodeRM`) so the project file stays correct.
5. **Verify**:
   - `grep` that each model is now declared exactly once in the project (`struct|class|enum|actor|protocol <Name>\b`).
   - `XcodeRefreshCodeIssuesInFile` on each new file, then `BuildProject` (SwiftLint must stay clean).
   - Run the package's tests (`swift test` in the package folder) — nothing should change behaviour.
6. **Report**: the final model → file table, the source file's fate (deleted / kept with leftovers), any access widened, and the build/test result. Don't commit; the programmer reviews and commits.

## Example

`/split-models Packages/App/Sources/FeatureEconomy/Models/EconomyModels.swift Economy`

Creates `Packages/App/Sources/FeatureEconomy/Models/Economy/` with `EconomicObservation.swift`, `YieldPoint.swift`, `YieldCurve.swift`, `InflationReading.swift`, `InflationExpectationsReading.swift`, `LaborMarketReading.swift`, `FundingConditionsReading.swift` (its nested `ReferenceRate` stays inside), then removes `EconomyModels.swift`.
