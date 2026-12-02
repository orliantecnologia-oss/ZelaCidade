# Accessibility Audit Report — `AnnouncementsScreen`

- **Target file:** `01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/announcements_screen.dart`
- **Directly rendered sub-widgets inspected:**
  - `AppSkeletonList`, `AppEmptyState`, `AppErrorView` (`packages/zela_core/lib/src/widgets/app_state_views.dart`)
  - `AppCard` (`packages/zela_core/lib/src/widgets/app_card.dart`)
  - `CristoItaperunaHero` (`packages/zela_core/lib/src/widgets/zela_brand.dart`)
- **Theme & test files inspected:**
  - `packages/zela_core/lib/src/theme/app_brand_tokens.dart`
  - `packages/zela_core/lib/src/theme/app_theme.dart`
  - `packages/zela_core/lib/src/theme/app_typography.dart`
  - `01_APLICATIVO_CIDADAO/test/widget_test.dart`

---

## Summary by Severity

| Severity | Count | Key Issues |
| :--- | :---: | :--- |
| **Critical** | 0 | — |
| **High** | 2 | Pinned status conveyed only via color; missing automated a11y widget tests |
| **Medium** | 2 | Missing semantic `header` traits on hero/card titles; hero text contrast risk under text scaling |
| **Low** | 1 | Card metadata `Row` cramping at large text scales & fragmented screen-reader announcements |

### Category Status Overview

1. **Semantics & Screen Readers:** Issues found (pinned state not announced, missing `header: true` on titles, fragmented metadata announcement). Note: `AppSkeletonList` and `AppErrorView` properly use `Semantics(container: true, liveRegion: true)`, and `CristoItaperunaHero` properly wraps its background image and `CustomPaint` in `ExcludeSemantics`.
2. **Tap Targets:** Pass. The only interactive elements on this screen are the `AppBar` back button and `AppErrorView`'s `FilledButton.icon` (`minimumSize: Size(48, 50)` in `AppTheme.filledButtonTheme`), both meeting 48×48 dp (Android) and 44×44 pt (iOS/Web).
3. **Visual & Color Contrast:** Issues found (color-only pinned indicator; hero scrim contrast risk when text wraps/scales). Standard text/background token pairs (`textPrimary`, `colorScheme.primary`, `secondaryText` on `surfaceElevated` and `civicTint`) pass WCAG AA (≥ 4.5:1) in both Light and Dark themes.
4. **Text Scaling:** Issues found (hero top padding vs. scrim under large `textScaler`; `Row` metadata cramping at `2.0x`). `CristoItaperunaHero` uses `minHeight` rather than fixed `height`, avoiding vertical clipping.
5. **Focus & Keyboard Navigation:** Pass. Standard `AppBar` and `FilledButton` focus traversal and visible focus borders (`AppTheme.filledButtonTheme`) are intact; no custom `GestureDetector` or overlaid FABs exist.
6. **Automated Accessibility Testing:** Issue found (`AnnouncementsScreen` is missing from `widget_test.dart`).

---

## Findings

### [HIGH] 1. Pinned announcement state is conveyed solely by color

- **File:** `01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/announcements_screen.dart` (lines 81–86)
- **Categories:** Semantics & Screen Readers (WCAG 1.3.1, 4.1.2) • Visual & Color Contrast (WCAG 1.4.1 Use of Color)
- **Defect:**
  When `item.isPinned` is `true`, the card only changes `backgroundColor` (`tokens.civicTint` vs. `tokens.surfaceElevated`) and `borderColor` (`tokens.civicBorder` vs. `tokens.borderSubtle`). There is no text label, icon, or semantic annotation indicating that the announcement is pinned. Screen reader users have no way to know a card is pinned, and low-vision or colorblind users will struggle to distinguish `#EDF4FF` from `#FFFFFF` (light mode) or `#101B33` from `#131A2A` (dark mode).
- **Concrete Code Fix:**
  Add a visible and screen-reader-accessible badge (e.g., `"Fixado"`) when `item.isPinned` is `true`:

```dart
// In announcements_screen.dart inside the card's Column (before/after the header Row):
if (item.isPinned) ...[
  Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          LucideIcons.pin,
          size: 13,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
        const SizedBox(width: 4),
        Text(
          'Comunicado fixado',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
        ),
      ],
    ),
  ),
  const SizedBox(height: 8),
],
```

---

### [HIGH] 2. No automated accessibility tests for `AnnouncementsScreen`

- **File:** `01_APLICATIVO_CIDADAO/test/widget_test.dart` (lines 133–186)
- **Category:** Automated Accessibility Testing
- **Defect:**
  `widget_test.dart` defines `_verifyScreen` which runs `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, and `1.3x` / `2.0x` text-scale overflow checks in Light and Dark themes, but `AnnouncementsScreen` is not included in the test suite. None of its states (loading, error, empty, data with pinned and unpinned items) are verified against Flutter's accessibility guidelines.
- **Concrete Code Fix:**
  Add a widget test for `AnnouncementsScreen` in `01_APLICATIVO_CIDADAO/test/widget_test.dart` (or a dedicated `test/announcements_screen_a11y_test.dart`) covering Light/Dark contrast, tap targets, labeled tap targets, and `1.3x`/`2.0x` font scaling:

```dart
import 'package:zela_cidadao/features/notifications/presentation/announcements_screen.dart';

testWidgets('Visual & A11y Gate: Comunicados', (tester) async {
  await _verifyScreen(
    tester: tester,
    name: 'citizen_announcements',
    builder: () => const AnnouncementsScreen(),
    captureGoldens: false,
  );
});
```

---

### [MEDIUM] 3. Hero title and announcement card titles lack semantic `header` traits

- **File:** `01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/announcements_screen.dart` (lines 55–64, 119–122)
- **Category:** Semantics & Screen Readers (WCAG 1.3.1 Info and Relationships, 2.4.6 Headings and Labels)
- **Defect:**
  Neither `'Comunicados de Itaperuna'` in the hero banner nor `item.title` in each announcement `AppCard` is wrapped in `Semantics(header: true, ...)`. Screen reader users (TalkBack / VoiceOver) cannot use heading navigation to jump between the page hero and individual announcements. (By contrast, `AppEmptyState` and `AppErrorView` already apply `Semantics(header: true)` to their titles.)
- **Concrete Code Fix:**
  Wrap both heading `Text` widgets with `Semantics(header: true, child: ...)`:

```dart
// Lines 55-64
Semantics(
  header: true,
  child: Text(
    'Comunicados de Itaperuna',
    style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
  ),
),

// Lines 119-122
Semantics(
  header: true,
  child: Text(
    item.title,
    style: Theme.of(context).textTheme.titleMedium,
  ),
),
```

---

### [MEDIUM] 4. Hero text contrast risk when text wraps or scales up

- **Files:**
  - `01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/announcements_screen.dart` (lines 45–78)
  - `packages/zela_core/lib/src/widgets/zela_brand.dart` (lines 433–453)
- **Categories:** Visual & Color Contrast (WCAG 1.4.3) • Text Scaling (WCAG 1.4.4)
- **Defect:**
  `AnnouncementsScreen` passes `padding: const EdgeInsets.fromLTRB(18, 72, 18, 18)` to `CristoItaperunaHero(minHeight: 176, ...)`. In `CristoItaperunaHero`, the dark bottom scrim only reaches `0.56` black opacity at `66%` of the widget's height (and is `0.06` at `45%`). When the user increases the system text scale (e.g., `2.0x`) or views on a narrow screen, the hero expands vertically while top padding stays `72` dp, pushing `'Comunicados de Itaperuna'` into the upper half of the banner over the bright sky photo (`#9AC9F5` / `#CDE7FE`) where white text can drop below the 4.5:1 / 3:1 contrast threshold.
- **Concrete Code Fix:**
  Ensure the text block has a readable dark backdrop regardless of how tall the text grows, or use a slightly stronger scrim / text container backdrop in `announcements_screen.dart`:

```dart
// Option A: Wrap the text column in a subtle dark gradient/container or increase top padding
// proportionally, e.g. in announcements_screen.dart:
CristoItaperunaHero(
  minHeight: 176,
  borderRadius: 22,
  imageAlignment: const Alignment(0.0, -0.25),
  child: Container(
    width: double.infinity,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.black.withValues(alpha: 0.25),
          Colors.black.withValues(alpha: 0.72),
        ],
      ),
    ),
    padding: const EdgeInsets.fromLTRB(18, 72, 18, 18),
    child: Column(
      // ...
    ),
  ),
)
```

---

### [LOW] 5. Card metadata `Row` can cramp at large text scales and produces fragmented screen-reader announcements

- **File:** `01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/announcements_screen.dart` (lines 89–117)
- **Categories:** Semantics & Screen Readers (WCAG 1.3.1) • Text Scaling (WCAG 1.4.4)
- **Defect:**
  1. The card header uses a `Row` with `Expanded(child: Text(item.originLabel))` alongside an unconstrained `Text(AppFormatters.shortDate(item.publishedAt))`. At `2.0x` text scale on narrow viewports, the date text takes up significant horizontal space, cramping `originLabel` into a narrow column.
  2. `originLabel` and `publishedAt` are announced as separate focus stops without context for the date. Grouping the metadata row with `MergeSemantics` and providing a clear semantic label for the date (e.g., `'Publicado em ...'`) makes navigation smoother.
- **Concrete Code Fix:**
  Group the metadata with `MergeSemantics` and allow graceful wrapping at large text scales:

```dart
MergeSemantics(
  child: Wrap(
    spacing: 8,
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.megaphone,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              item.originLabel,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ),
        ],
      ),
      Semantics(
        label: 'Publicado em ${AppFormatters.shortDate(item.publishedAt)}',
        child: ExcludeSemantics(
          child: Text(
            AppFormatters.shortDate(item.publishedAt),
            style: Theme.of(context).textTheme.labelSmall?.tabular,
          ),
        ),
      ),
    ],
  ),
),
```
