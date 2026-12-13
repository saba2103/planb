# P01 Implementation Plan — Design Tokens, Theme (Light + Dark) and 5-Tab App Shell

## 1. Sources Reviewed
- `AGENTS.md`, `docs/decisions.md`, `docs/figma-map.md`, `docs/build-log.md`
- `docs/planb-product-understanding.md` (§2 Navigation, §6 Visual design notes)
- `docs/planb-tech-stack.md` (§2 Framework and UI)
- Figma file `Plan B` (`5QrQkbj2GES106rhZHk2P9`) via Figma MCP:
  - Variable collections: `Primitives` (153 vars), `Semantics` (44 vars, Light + Dark modes), `Components` (337 vars, Light + Dark resolved + scalar metrics)
  - Local text styles (26 Montserrat styles from `heading/h1` 64 Bold down to `captions-sm/regular` 10 Regular)
  - Design system frames: Colours (`2157:47494`), Brand (`2157:48494`), Iconography (`2157:48454`), Navigation (`2157:48331`), Atoms (`2157:47513`), Molecules (`2157:48049`), Organisms (`2157:48320`)
  - Dark mode frames (`2183:73951`: Home, Calendar, Todo, Task Dump, Charts Day)
  - Responsive frames: Tablet Nav Rail (`2184:75128`) and Desktop Side Nav (`2185:75142`)

## 2. Architecture & Deliverables

### Step 1: Figma Variables Export & Token Generator (`tool/` -> `lib/core/theme/tokens.dart`)
- Commit exported Figma variables and text styles to `tool/figma_variables.json`.
- Write `tool/generate_tokens.dart` (pure Dart script runnable via `fvm dart run tool/generate_tokens.dart`) that deterministically generates `lib/core/theme/tokens.dart` (with `// GENERATED CODE - DO NOT MODIFY BY HAND` header).
- Generated `PlanBTokens` classes expose:
  - Primitive & brand/accent/semantic/section colours (`brandBlue #002DFF`, `brandGreen #37C058`, `brandOrange #FB8B28`, accents `red`, `green`, `pink`, `blue`, `yellow`, `orange`, `grey`, `light`, semantic Fixed = red, Flexible = yellow, Available = hatched grey base/stripe).
  - Light and Dark resolved semantic & component colour token sets (`PlanBColorTokens.light` and `PlanBColorTokens.dark`).
  - Documented dark-mode hierarchy/contrast overrides applied cleanly by the generator (marked in JSON metadata + generator comments):
    - `textSecondary` in dark mode: `#999999` (neutral-400) instead of Figma's `#FFFFFF` (known flag in `docs/figma-map.md`).
    - `footerSecondary` in dark mode: `#595959` / `#666666` (muted neutral) instead of `#FFFFFF`.
    - `onBrand` / primary button foreground & Charts centre button icon in dark mode: `#FFFFFF` instead of `#000000` (fixes unreadable black-on-`#002DFF` caused by Figma's `text/invert` alias).
    - Coloured section TitleBars (Blue, Green, Orange): `#FFFFFF` text/icon in both light and dark modes.
    - Error surface/border in dark mode: `#FA3532` (instead of Figma's broken `#FB8B28` / `#002DFF` dark aliases).
    - Subtle pill/badge surface in dark mode (`neutral30` equivalent): `#333333` so TaskTypeIcon and duration chips stay legible on `#262626` cards.
  - Spacing (`spacing0`..`spacing22`), radii (`radiusButton = 8`, `radiusTaskList = 12`, `radiusTaskBlock = 16`, `radiusBottomSheet = 20`, `radiusPill = 999`, etc.), component paddings, border widths, and icon/element sizes.
  - All 26 Montserrat `TextStyle` definitions (`h1`..`h6`, `display*`, `body*`, `button*`, `link`, `paragraph*`, `paragraphSm*`, `captions*`, `captionsSm*`).

### Step 2: `PlanBTheme`, `ThemeMode` Provider, `LabelColour`, `TaskKind`, and `HatchedFillPainter`
- `lib/core/theme/planb_theme.dart`:
  - `PlanBTheme extends ThemeExtension<PlanBTheme>` carrying semantic colour tokens, typography, spacing, radii, and component tokens, with `copyWith` and `lerp`.
  - `BuildContext` extension (`context.planB`) for ergonomic token access.
  - `buildPlanBThemeData(Brightness brightness)` returning a standalone `material_ui` `ThemeData` configured with Montserrat, `ColorScheme`, and `PlanBTheme` extension.
- `lib/core/theme/theme_mode_provider.dart`:
  - Riverpod 3 `@riverpod` `ThemeModeController` notifier defaulting to `ThemeMode.system` with `setThemeMode(ThemeMode)` ready for Settings (P09b).
- `lib/core/theme/label_colour.dart`:
  - `LabelColour` enum keyed by palette key (`red`, `green`, `pink`, `blue`, `yellow`, `orange`, `grey`, `light`) with `key`, `displayName`, `fromKey(String?)`, `resolve(Brightness)`, `foregroundOn(Brightness)`, and `noLabel(Brightness)` (subtle grey).
- `lib/features/tasks/domain/task_kind.dart`:
  - Pure Dart `TaskKind` enum (`fixed`, `flexible`) with display labels ("Fixed", "Flexible").
- `lib/core/widgets/hatched_fill.dart`:
  - `HatchedFillPainter` (`CustomPainter`) + static `paintHatchedRect`/`paintHatchedPath` helpers + `HatchedFill` widget drawing 45° subtle diagonal hatch lines over the available-time base colour, themed for light and dark.

### Step 3: Shared Widgets (`lib/core/widgets/`) & Debug Gallery (`/dev/gallery`)
All built strictly with `package:material_ui/material_ui.dart` and `context.planB` / `PlanBTokens` (zero hard-coded colours, sizes, radii, or fonts) and ≥ 44 px interactive tap targets:
1. `PlanBButton`: `Primary`, `Secondary`, `Tertiary`, `Outline`, `Ghost`; default/hover/pressed/disabled states; optional leading/trailing icons; full-width option.
2. `PlanBTextInput`: optional title, placeholder, error state + error text, disabled state, trailing icon, hover/focused/error borders.
3. `PlanBChipSm`: default & selected pill chips.
4. `PlanBFilterChip`: `defaultChip`, `wip`, `overdue`, `brand`, `inverted` pill chips.
5. `PlanBToggle`: animated on/off pill toggle wrapped in ≥ 44 px tap target.
6. `PlanBAvatar`: circular avatar (initials or image) for TitleBar, NavRail, and SideNav.
7. `PlanBTitleBar`: `brand` mode (Plan B logo + New Task CTA + avatar) and `section` mode (optional back chevron + title + avatar in `surface`, `blue`, `green`, `orange`).
8. `PlanBFooter`: large muted screen tagline + "Crafted with love from Team Plan B ❤️", with presets for Home, Calendar, Charts, Todo, Task Dump.
9. `PlanBEmptyState`: calm empty message + optional secondary CTA button.
10. `PlanBOptionsMenu`: `⋮` icon button with semantic label opening a themed popup menu supporting normal and `isDestructive` error items.
11. `PlanBColourSwatchPicker`: 8 `LabelColour` circular swatches with default, hover, and selected ring states.
12. `PlanBTaskTypeIcon`: subtle circle badge with lock (`TaskKind.fixed`) or swap arrows (`TaskKind.flexible`).
13. `PlanBTaskListItem`: colour dot, bold task title, `PlanBTaskTypeIcon`, duration pill, optional time range, and responsive wrapping at 200% text scale.
14. `DevGalleryScreen` (`lib/core/widgets/dev_gallery_screen.dart`): mounted at `/dev/gallery` only when `kDebugMode` is true, showcasing every component and state in both Light and Dark themes.

### Step 4: Responsive 5-Tab Navigation Shell & Placeholder Screens
- `lib/core/router/app_router.dart`:
  - Riverpod provider returning `GoRouter` with `StatefulShellRoute.indexedStack` across 5 branches in canonical order (`docs/decisions.md`):
    1. `/home` — Home (`PlanBTitleBar.brand`, Footer: `"Your day.\nReverse engineered."`)
    2. `/calendar` — Calendar (`PlanBTitleBar.section` blue, Footer: `"Crafted for the chaos\nof everyday life"`)
    3. `/charts` — Charts (`PlanBTitleBar.brand`, Footer: `"Less hustle.\nMore intention."`)
    4. `/todo` — Todo (`PlanBTitleBar.section` green, Footer: `"Sometimes,\nsimple wins."`)
    5. `/dump` — Task Dump (`PlanBTitleBar.section` orange, Footer: `"Your brain's\nsecond pocket!"`)
  - Debug-only top-level route `/dev/gallery`.
- `lib/core/widgets/app_shell.dart`:
  - Breakpoints via `LayoutBuilder` / `MediaQuery.sizeOf(context).width`:
    - `< 600 px`: `PlanBBottomNavBar` (icon-only with semantic labels, filled blue square centre Charts tab, curved brand-blue bump under selected tab).
    - `600 .. 1024 px`: `PlanBNavRail` (96 px rail with P/B monogram, `+` New Task button, 5 labelled destinations, bottom avatar).
    - `> 1024 px`: `PlanBSideNav` (248 px sidebar with Plan B + "Plan backwards" badge, full-width `+ New Task` button, 5 destinations, bottom countdown placeholder card + profile row).
- Placeholder screens under `lib/features/{home,calendar,charts,todo,task_dump}/presentation/`:
  - Scrollable placeholder content (using shared widgets + `HatchedFill` preview) with `PageStorageKey` so scroll position is visibly preserved when switching tabs.

### Step 5: Tests, Goldens & Platform Verification
- Unit tests: token generator consistency check, `LabelColour`, `PlanBTheme` & `themeModeProvider`, `TaskKind`, `HatchedFillPainter`.
- Widget tests: all shared components (states, 200% text scale, ≥ 44 px tap targets, semantics), `/dev/gallery`, 5-tab navigation shell (scroll preservation across tabs, browser history/URL changes, responsive breakpoint switching at 390 / 600 / 834 / 1024 / 1440 px).
- Golden tests (`test/goldens/`): Gallery and all 5 tab placeholders in light and dark at `390×850`, `834×1194`, and `1440×1024` widths, loading bundled Montserrat font in tests.
- Run `dart format`, `flutter analyze`, `flutter test`, and verify live on Chrome (`--wasm`), iOS simulator, and Android emulator/APK build.
- Write `plan/runner/reports/P01.json`, append to `docs/build-log.md`, and make clean incremental commits prefixed `P01:`.

## 3. Known Product Questions to Record (Non-Blocking)
1. Tablet/Desktop rail & side nav tab order: Figma responsive frames (`2184:75151`, `2185:75171`) show `Home, Calendar, Todo, Task Dump, Charts, Settings` (6 items), while `docs/decisions.md` specifies 5 tabs in order `Home · Calendar · Charts · Todo · Task Dump`. P01 follows `docs/decisions.md` for the 5 shell tabs; confirm whether Tablet/Desktop should reorder Charts after Task Dump and add a dedicated Settings rail item in P09b.
2. Calendar screen footer tagline: Figma's Footer component includes `"Crafted for the chaos of everyday life"` (Default) and `"Life's messy. We're your clean-up crew."` (Variant2), while Calendar frames don't show a footer. P01 uses `"Crafted for the chaos\nof everyday life"` for Calendar; confirm preference.
