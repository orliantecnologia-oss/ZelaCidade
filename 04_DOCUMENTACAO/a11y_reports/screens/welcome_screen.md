# Accessibility Audit Report: `WelcomeScreen`

- **Target file:** `01_APLICATIVO_CIDADAO/lib/features/onboarding/presentation/welcome_screen.dart`
- **Custom sub-widgets inspected:**
  - `ZelaLogoMark`, `YellowBrushUnderline`, `CristoItaperunaHero` (`packages/zela_core/lib/src/widgets/zela_brand.dart`)
  - `AppPressable` (`packages/zela_core/lib/src/widgets/app_pressable.dart`)
  - `AppCard` (`packages/zela_core/lib/src/widgets/app_card.dart`)
  - `InstitutionalBanner` (`packages/zela_core/lib/src/widgets/app_badges.dart`)
- **Theme & test files inspected:**
  - `packages/zela_core/lib/src/theme/app_brand_tokens.dart`
  - `packages/zela_core/lib/src/theme/app_theme.dart`
  - `01_APLICATIVO_CIDADAO/test/widget_test.dart`

---

## Summary by Severity

| Severity | Count | Key Areas |
| --- | :---: | --- |
| Critical | 0 | — |
| High | 3 | Text truncation (`maxLines: 1`) on primary CTA, city selector, and brand mark under large text scaling |
| Medium | 5 | Fragmented heading semantics, missing city selector context, missing selection/status semantics in bottom sheet, fixed-width brush underline, untested bottom sheet in a11y test suite |
| Low | 1 | Unnecessary `Expanded(flex: 0)` wrapper in scrollable column |

---

## Findings

### High

#### 1. Primary CTA button text truncates at large text scales
- **File:** `01_APLICATIVO_CIDADAO/lib/features/onboarding/presentation/welcome_screen.dart`
- **Lines:** 471–478
- **Category:** Text scaling
- **Defect:** The `'Começar agora'` `FilledButton` constrains its label to `maxLines: 1` with `overflow: TextOverflow.ellipsis`. When a user enables a large system text scale factor (e.g., 2.0x) on a compact device, the primary call-to-action label is truncated with an ellipsis instead of wrapping cleanly inside the flexible button height (`minimumSize: Size(double.infinity, 54)`).
- **Fix:** Allow the button text to wrap naturally by removing `maxLines: 1` and `overflow: TextOverflow.ellipsis`:
```dart
Flexible(
  child: Text(
    'Começar agora',
    textAlign: TextAlign.center,
  ),
),
```

#### 2. City selector button text truncates at large text scales
- **File:** `01_APLICATIVO_CIDADAO/lib/features/onboarding/presentation/welcome_screen.dart`
- **Lines:** 544–557
- **Category:** Text scaling
- **Defect:** The city selector `TextButton.icon` sets `maxLines: 1` and `overflow: TextOverflow.ellipsis` on `Text(muni.displayCity)`. At large text scales or with longer municipality names, the city name will be clipped with an ellipsis.
- **Fix:** Remove `maxLines: 1` and `overflow: TextOverflow.ellipsis` so the pill expands vertically if needed:
```dart
Flexible(
  child: Text(
    muni.displayCity,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w600,
    ),
  ),
),
```

#### 3. Brand mark text truncates with `maxLines: 1` under extreme text scaling
- **File:** `packages/zela_core/lib/src/widgets/zela_brand.dart`
- **Lines:** 48–71
- **Category:** Text scaling
- **Defect:** `ZelaLogoMark` enforces `maxLines: 1` and `overflow: TextOverflow.ellipsis` on both `'ZelaCidade'` and `'ITAPERUNA • RJ'`. On narrow viewports with large system font sizes, the brand subtitle or title can clip with an ellipsis.
- **Fix:** Remove `maxLines: 1` and `overflow: TextOverflow.ellipsis` (or use `FittedBox(fit: BoxFit.scaleDown)` within reasonable bounds while keeping readability) so text is not silently truncated.

---

### Medium

#### 4. Main hero headline is fragmented across three semantic nodes and only the first line is a heading
- **File:** `01_APLICATIVO_CIDADAO/lib/features/onboarding/presentation/welcome_screen.dart`
- **Lines:** 340–395
- **Category:** Semantics and screen readers
- **Defect:** `Semantics(header: true)` only wraps `'Cuide da cidade'` (line 340). The rest of the sentence—`'com um '` (line 365) and `YellowBrushUnderline(word: 'toque.')` (line 379)—are separate `Text` widgets outside the `Semantics(header: true)` node. Screen readers announce three separate swipe stops and only mark the first fragment as a heading.
- **Fix:** Wrap the entire two-line heading block in a single `Semantics` node with `header: true` and `ExcludeSemantics` on its visual children:
```dart
Semantics(
  header: true,
  label: 'Cuide da cidade com um toque.',
  child: ExcludeSemantics(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Cuide da cidade',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
                height: 1.14,
              ),
        ),
        const SizedBox(height: 2),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'com um ',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                    height: 1.14,
                  ),
            ),
            YellowBrushUnderline(
              word: 'toque.',
              drawProgress: _brushAnim.value,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: primary,
                    height: 1.14,
                  ),
            ),
          ],
        ),
      ],
    ),
  ),
),
```

#### 5. City selector button lacks semantic context and action hint
- **File:** `01_APLICATIVO_CIDADAO/lib/features/onboarding/presentation/welcome_screen.dart`
- **Lines:** 517–567
- **Category:** Semantics and screen readers
- **Defect:** The `TextButton.icon` only exposes `muni.displayCity` (e.g., `"Itaperuna - RJ"`) to screen readers. Without context, screen reader users are not informed that this button shows the active city or opens the city selection and transparency sheet.
- **Fix:** Wrap the label content in `Semantics` (preserving `TextButton`'s `button: true` and `onTap` action):
```dart
label: Semantics(
  label: 'Cidade ativa: ${muni.displayCity}. Alterar cidade ou ver transparência',
  child: ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            muni.displayCity,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          LucideIcons.chevronDown,
          size: 15,
          color: tokens.textSecondary,
        ),
      ],
    ),
  ),
),
```

#### 6. Municipality options in bottom sheet hide status and selection state from screen readers
- **File:** `01_APLICATIVO_CIDADAO/lib/features/onboarding/presentation/welcome_screen.dart` (lines 115–157) and `packages/zela_core/lib/src/widgets/app_pressable.dart` (lines 17, 77–81)
- **Category:** Semantics and screen readers
- **Defect:** `AppPressable` defaults `excludeChildSemantics = true`, which suppresses the child `Text` (`(Piloto ativo)` / `(Expansão prevista)`) and the `LucideIcons.circleCheck` active indicator. The `semanticLabel` passed in `_openCityAndGovernanceSheet` is only `'Selecionar cidade ${m.displayCity}'`, and `AppPressable` does not expose `Semantics(selected: ...)`. Screen reader users cannot tell which city is currently active or whether a city is an active pilot or planned expansion.
- **Fix:** Add an optional `bool selected = false` property to `AppPressable` (forwarded to `Semantics(selected: selected)`), and include the city status in `semanticLabel`:
```dart
// In welcome_screen.dart:
final statusLabel = m.slug == 'itaperuna-rj'
    ? 'Piloto ativo'
    : 'Expansão prevista';
final isSelected = m.id == activeMuni.id;

AppPressable(
  selected: isSelected,
  semanticLabel: 'Selecionar cidade ${m.displayCity}, $statusLabel',
  onTap: () async { ... },
  child: ...
)
```

#### 7. `YellowBrushUnderline` uses a fixed `86px` width that does not scale with text size
- **File:** `packages/zela_core/lib/src/widgets/zela_brand.dart`
- **Lines:** 238–251
- **Category:** Text scaling
- **Defect:** `CustomPaint(size: const Size(86, 8))` hardcodes a width of `86` logical pixels regardless of `MediaQuery.textScalerOf(context)`. When the user increases the system text scale factor, `'toque.'` grows wider than `86px`, leaving the underline misaligned and too short.
- **Fix:** Use `IntrinsicWidth` with `CrossAxisAlignment.stretch` so the `CustomPaint` automatically matches the scaled width of `Text(word)`:
```dart
return IntrinsicWidth(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(word, style: style),
      const SizedBox(height: 1),
      SizedBox(
        height: 8,
        child: CustomPaint(
          painter: _YellowBrushPainter(
            color: yellow,
            progress: drawProgress,
          ),
        ),
      ),
    ],
  ),
);
```

#### 8. Automated accessibility tests do not cover `_openCityAndGovernanceSheet` or verify semantics/truncation
- **File:** `01_APLICATIVO_CIDADAO/test/widget_test.dart`
- **Lines:** 68–145
- **Category:** Automated accessibility testing
- **Defect:** `_verifyScreen` runs `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` on `WelcomeScreen` in its initial state, but never opens `_openCityAndGovernanceSheet` (tapping the city selector) to verify the modal bottom sheet's contrast, tap targets, labels, and 2.0x text scaling.
- **Fix:** Add a widget test in `widget_test.dart` that taps the city selector button, pumps the bottom sheet, and runs all four `meetsGuideline(...)` checks in both light and dark themes plus `textScale: 2.0`.

---

### Low

#### 9. Unnecessary `Expanded(flex: 0, ...)` wrapper inside `Column`
- **File:** `01_APLICATIVO_CIDADAO/lib/features/onboarding/presentation/welcome_screen.dart`
- **Lines:** 287–289
- **Category:** Text scaling / layout cleanliness
- **Defect:** Wrapping the lower `Stack` in `Expanded(flex: 0, ...)` inside the outer `Column` (which is itself inside `ConstrainedBox` + `SingleChildScrollView`) is redundant because `flex: 0` disables flex expansion.
- **Fix:** Remove the `Expanded(flex: 0, ...)` wrapper and place the `Stack` directly as a child of the outer `Column`.

---

## Passing Checks

- **Tap targets:** All interactive controls (`FilledButton` at `54dp` height, `OutlinedButton` at `52dp` height, city selector `TextButton.icon` at `168x48dp`, and `AppPressable` with `minSize: 48dp`) meet Android (`48x48dp`) and iOS/Web (`44x44dp`) minimum target sizes.
- **Visual & color contrast:** All text/background pairs in both `AppTheme.light` and `AppTheme.dark` meet WCAG AA/AAA contrast ratios (`#0F172A`/`#475569`/`#0D47A1` on `#FFFFFF` and `#EDF4FF`; `#F8FAFC`/`#CBD5E1`/`#60A5FA` on `#131A2A` and `#101B33`; `#0B0F17` on `#60A5FA`). Decorative hero imagery (`CristoItaperunaHero`) and bottom waves (`_WelcomeBottomWavesPainter`) are excluded from semantics.
- **Focus & keyboard navigation:** Standard Material buttons and `AppPressable` (`FocusableActionDetector` with `Enter`/`Space` shortcuts and a `2.2px` focus border) support keyboard navigation in logical top-to-bottom order.
- **Reduced motion:** `WelcomeScreen` and `CristoItaperunaHero` both check `MediaQuery.disableAnimationsOf(context)` and skip entrance/ambient animations when enabled.
