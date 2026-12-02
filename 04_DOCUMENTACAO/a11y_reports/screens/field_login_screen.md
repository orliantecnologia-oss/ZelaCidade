# Accessibility Audit Report — `FieldLoginScreen`

- **Target file**: [`field_login_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart)
- **Directly rendered custom sub-widgets**: [`AppCard`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
- **Theme & tokens inspected**: [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart), [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
- **Automated tests inspected**: [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart)

---

## Executive Summary

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 2 |
| Medium | 5 |
| Low | 2 |

`FieldLoginScreen` has a solid accessibility baseline: tap targets meet Material/WCAG sizing (`FilledButton` 50dp height, `IconButton` 48x48dp), `MediaQuery.disableAnimationsOf(context)` is respected, form fields have `labelText` and `tooltip` on the password toggle, focus borders are defined in `AppTheme`, and `widget_test.dart` already runs Flutter's `meetsGuideline` checks in light mode. The main gaps are missing `liveRegion` semantics on the error banner, forced single-line truncation (`maxLines: 1`) on header text under text scaling, missing `header` semantics, dark-mode contrast on the decorative wrench icon, color-only error presentation, and missing test coverage for error/validation states.

---

## Findings by Severity

### Critical

None.

---

### High

#### 1. Error banner lacks `liveRegion` semantics for screen reader announcements
- **Category**: 1. Semantics and screen readers
- **Location**: [`field_login_screen.dart` (L141–L157)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L141-L157)
- **Defect**: When sign-in fails and `_error` becomes non-null, the error message is rendered inside a plain `Container` and `Text` without `Semantics(container: true, liveRegion: true)`. Screen readers (TalkBack / VoiceOver) will not automatically announce the authentication failure when it appears dynamically.
- **Code Fix**:
```dart
if (_error != null) ...[
  Semantics(
    container: true,
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.dangerBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              LucideIcons.circleAlert,
              size: 16,
              color: tokens.danger,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: tokens.danger),
            ),
          ),
        ],
      ),
    ),
  ),
  const SizedBox(height: 12),
],
```

#### 2. Header title and subtitle truncate at large text scales (`maxLines: 1`)
- **Category**: 4. Text scaling
- **Location**: [`field_login_screen.dart` (L106–L117)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L106-L117)
- **Defect**: Both `'ZelaCidade Equipes'` and `'Ambiente operacional de campo'` set `maxLines: 1` and `overflow: TextOverflow.ellipsis`. Inside a 390dp viewport (minus 48dp horizontal padding, 44dp icon box, and 12dp gap = ~286dp width), increasing the system text scale factor (e.g. 1.5x–2.0x) causes text truncation with ellipsis even though the page is inside a `SingleChildScrollView` with unbounded vertical space.
- **Code Fix**:
```dart
Expanded(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text(
          'ZelaCidade Equipes',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      Text(
        'Ambiente operacional de campo',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  ),
),
```

---

### Medium

#### 3. Page and form headings lack `Semantics(header: true)`
- **Category**: 1. Semantics and screen readers
- **Location**: [`field_login_screen.dart` (L106–L110)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L106-L110), [`field_login_screen.dart` (L131–L134)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L131-L134)
- **Defect**: Neither `'ZelaCidade Equipes'` nor `'Entrar no turno'` is marked with `Semantics(header: true)`. Screen reader users navigating by headings cannot jump directly to the brand header or the login form heading.
- **Code Fix**:
```dart
Semantics(
  header: true,
  child: Text(
    'Entrar no turno',
    style: Theme.of(context).textTheme.headlineSmall,
  ),
),
```

#### 4. Error banner communicates failure using color only
- **Category**: 3. Visual and color contrast
- **Location**: [`field_login_screen.dart` (L141–L157)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L141-L157)
- **Defect**: The error container relies exclusively on `tokens.dangerBg` and `tokens.danger` text color without an error icon or visual indicator, making it harder for colorblind users to distinguish an error state from regular informational copy.
- **Code Fix**: Add an error icon (`LucideIcons.circleAlert` in `tokens.danger`) beside the error text (as shown in Finding #1).

#### 5. Hardcoded `Colors.white` icon on `tokens.success` fails contrast in Dark Mode (1.92:1)
- **Category**: 3. Visual and color contrast
- **Location**: [`field_login_screen.dart` (L88–L99)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L88-L99), [`app_brand_tokens.dart` (L52, L143)](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart#L52)
- **Defect**: The brand badge uses `color: tokens.success` with a hardcoded `Colors.white` icon. In Light Mode (`#047857`), contrast is 5.48:1; however, in Dark Mode `tokens.success` resolves to `AppColors.successDark` (`#34D399`), yielding only **1.92:1** contrast against `#FFFFFF` (below the 3:1 WCAG 1.4.11 non-text contrast threshold).
- **Code Fix**:
```dart
Container(
  width: 44,
  height: 44,
  decoration: BoxDecoration(
    color: tokens.success,
    borderRadius: BorderRadius.circular(12),
  ),
  child: Icon(
    LucideIcons.wrench,
    color: Theme.of(context).colorScheme.onSecondary,
    size: 22,
  ),
),
```

#### 6. Keyboard submission (`onFieldSubmitted`) does not guard against duplicate submits while loading
- **Category**: 5. Focus and keyboard navigation
- **Location**: [`field_login_screen.dart` (L31–L36, L176)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L31-L36)
- **Defect**: While `FilledButton` disables `onPressed` when `_loading` is `true`, pressing Enter/Done on the password field invokes `onFieldSubmitted: (_) => _submit()`, which has no `if (_loading) return;` guard and can trigger concurrent `signIn` calls via keyboard navigation.
- **Code Fix**:
```dart
Future<void> _submit() async {
  if (_loading) return;
  if (!(_formKey.currentState?.validate() ?? false)) return;
  // ...
}
```

#### 7. Automated accessibility tests do not cover error/validation states or password toggle
- **Category**: 6. Automated accessibility testing
- **Location**: [`widget_test.dart` (L54–L90)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart#L54-L90)
- **Defect**: `widget_test.dart` tests `FieldLoginScreen` only in its initial default state. It does not verify `textContrastGuideline`, `labeledTapTargetGuideline`, or `liveRegion` semantics when validation errors or sign-in errors (`_error != null`) are displayed, nor does it test toggling password visibility (`Mostrar senha` / `Ocultar senha`) or run tap-target/label guidelines in Dark Mode.
- **Code Fix**: Add a dedicated widget test in [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart) that clears the identifier field, submits to trigger validation errors, toggles the password visibility `IconButton`, and runs `meetsGuideline(textContrastGuideline)` and `meetsGuideline(labeledTapTargetGuideline)` in both Light and Dark themes.

---

### Low

#### 8. Decorative brand icon container is not explicitly wrapped in `ExcludeSemantics`
- **Category**: 1. Semantics and screen readers
- **Location**: [`field_login_screen.dart` (L88–L100)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L88-L100)
- **Defect**: Although `Icon(LucideIcons.wrench)` omits `semanticLabel`, wrapping the purely decorative badge `Container` in `ExcludeSemantics` makes the intent explicit and prevents accidental semantics leakage if children change.
- **Code Fix**:
```dart
ExcludeSemantics(
  child: Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: tokens.success,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(
      LucideIcons.wrench,
      color: Theme.of(context).colorScheme.onSecondary,
      size: 22,
    ),
  ),
),
```

#### 9. Text fields lack `autofillHints` for assistive credential input
- **Category**: 5. Focus and keyboard navigation
- **Location**: [`field_login_screen.dart` (L158–L199)](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/auth/presentation/field_login_screen.dart#L158-L199)
- **Defect**: Neither `TextFormField` specifies `autofillHints` (`AutofillHints.username` / `AutofillHints.email` and `AutofillHints.password`), reducing ease of input for users relying on password managers or assistive input services.
- **Code Fix**: Wrap the `Column` inside `Form` with `AutofillGroup` and add `autofillHints: const [AutofillHints.username]` to the identifier field and `autofillHints: const [AutofillHints.password]` to the password field.

---

## Category Checklist Summary

| Category | Status | Notes |
| --- | --- | --- |
| 1. Semantics & screen readers | Needs fixes | Missing `liveRegion` on error banner, missing `header` semantics, decorative badge not wrapped in `ExcludeSemantics`. |
| 2. Tap targets | Pass | `FilledButton` (48x50), `IconButton` (48x48), and `TextFormField`s meet Android/iOS/Web minimums. |
| 3. Visual & color contrast | Needs fixes | Text contrast passes in light/dark; dark-mode wrench icon (`#FFFFFF` on `#34D399`, 1.92:1) and color-only error banner need fixes. |
| 4. Text scaling | Needs fixes | `maxLines: 1` + `TextOverflow.ellipsis` on header title/subtitle causes truncation at large font sizes. |
| 5. Focus & keyboard navigation | Needs fixes | Logical top-to-bottom focus order and visible focus borders in `AppTheme`; add `_loading` guard in `_submit()` and `autofillHints`. |
| 6. Automated a11y testing | Needs fixes | `widget_test.dart` runs all 4 guidelines in light mode and contrast in dark mode, but misses error/validation states and password toggle checks. |
