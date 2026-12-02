# Accessibility Audit Report — `AdminLoginScreen`

- **Target file**: [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart)
- **Directly rendered custom sub-widgets inspected**:
  - `AppCard` in [app_card.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
  - `InstitutionalBanner` in [app_badges.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart#L181-L272)
- **Theme & tokens inspected**:
  - `AppColors` & `AppBrandTokens` in [app_brand_tokens.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
  - `AppTheme` in [app_theme.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
- **Automated tests inspected**:
  - [widget_test.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart)

---

## Executive Summary

| Severity | Count |
| --- | :---: |
| Critical | 0 |
| High | 2 |
| Medium | 4 |
| Low | 2 |

`AdminLoginScreen` has solid baseline accessibility: standard Material form controls and buttons meet `48x48` tap target requirements via `AppTheme`, color tokens in both light and dark themes meet WCAG AA contrast ratios, animations respect `MediaQuery.disableAnimationsOf(context)`, and `widget_test.dart` runs Flutter's four accessibility guidelines on the initial login state.

The main gaps are: missing `liveRegion: true` announcements for async/MFA errors, focus loss after a failed login attempt, missing `Semantics(header: true)` on headings, color-only error styling in the MFA step, potential text truncation (`maxLines: 1`) under large text scaling, and untested MFA/error states in `widget_test.dart`.

---

## Findings by Severity

### Critical

_No critical accessibility defects were found._

---

### High

#### 1. Dynamic error messages lack `liveRegion: true` semantics
- **File**: [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L283-L292) (MFA step) and [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L398-L414) (Credentials step)
- **Category**: Semantics and screen readers (WCAG 4.1.3 Status Messages)
- **Defect**: When `_submitCredentials()` or `_confirmMfa()` fails and updates `_errorText`, the error `Text` is rendered without `Semantics(container: true, liveRegion: true)`. Screen reader users (TalkBack / VoiceOver) receive no automatic announcement that login or MFA verification failed.
- **Code fix**:
```dart
if (_errorText != null) ...[
  const SizedBox(height: 12),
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
        children: [
          Icon(LucideIcons.circleAlert, size: 16, color: tokens.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorText ?? '',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.danger,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    ),
  ),
],
```

#### 2. Focus is discarded on failed login submission
- **File**: [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L36-L61)
- **Category**: Focus and keyboard navigation (WCAG 2.4.3 Focus Order)
- **Defect**: `_submitCredentials()` calls `FocusManager.instance.primaryFocus?.unfocus()` at line 38 before awaiting `signIn()`. If `signIn()` returns `AppError`, focus is never restored to any form control or error container, forcing keyboard and switch-access users to tab through the entire page again.
- **Code fix**:
```dart
final _emailFocusNode = FocusNode();

@override
void dispose() {
  _emailFocusNode.dispose();
  _emailCtrl.dispose();
  _passwordCtrl.dispose();
  _mfaCtrl.dispose();
  super.dispose();
}

// In _submitCredentials():
switch (res) {
  case AppSuccess<UserProfile>():
    await HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() => _mfaStep = true);
  case AppError<UserProfile>(:final failure):
    await HapticFeedback.heavyImpact();
    setState(() => _errorText = failure.message);
    _emailFocusNode.requestFocus();
}
```
Attach `focusNode: _emailFocusNode` to the email `TextFormField` at line 354.

---

### Medium

#### 3. Visual headings lack `Semantics(header: true)`
- **File**: [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L174-L177), [L221-L224](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L221-L224), [L254-L257](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L254-L257), [L315-L318](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L315-L318)
- **Category**: Semantics and screen readers (WCAG 1.3.1 Info and Relationships)
- **Defect**: Primary visual headings (`'ZelaCidade Admin'`, `'Central de Triagem, Ordens de Serviço e Transparência Urbana'`, `'Verificação em duas etapas (MFA)'`, and `'Entrar na Central de Gestão'`) are plain `Text` widgets without `Semantics(header: true)`, preventing screen reader users from navigating by headings.
- **Code fix**:
```dart
Semantics(
  header: true,
  child: Text(
    'Entrar na Central de Gestão',
    style: Theme.of(context).textTheme.headlineSmall,
  ),
),
```
Apply the same `Semantics(header: true, ...)` wrapper to the headings at lines 174, 221, and 254.

#### 4. Error state in MFA step is conveyed only by color
- **File**: [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L267-L292)
- **Category**: Visual and color contrast (WCAG 1.4.1 Use of Color)
- **Defect**: In the MFA step, `_errorText` is rendered solely as red `Text` (`color: tokens.danger`) without an error icon, container border, or `InputDecoration.errorText` on `_mfaCtrl`. Colorblind users may not distinguish the message from standard helper text.
- **Code fix**: Pass `errorText: _errorText` directly to `InputDecoration` on the MFA `TextField` (or render an icon + `liveRegion` container as shown in Finding 1):
```dart
TextField(
  controller: _mfaCtrl,
  // ...
  decoration: InputDecoration(
    labelText: 'Código de 6 dígitos',
    prefixIcon: const Icon(LucideIcons.shieldCheck),
    errorText: _errorText,
  ),
),
```

#### 5. Hardcoded `maxLines: 1` with `TextOverflow.ellipsis` can truncate text under large text scaling
- **File**: [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L341-L345) and [L419-L423](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L419-L423)
- **Category**: Text scaling (WCAG 1.4.4 Resize Text)
- **Defect**: Both the `DropdownMenuItem` text (`role.label`) and the primary `FilledButton.icon` label (`'Validando...'` / `'Continuar'`) specify `maxLines: 1` and `overflow: TextOverflow.ellipsis`. On narrow viewports with increased system text scale (e.g., 1.5x–2.0x), labels will truncate with `...` instead of wrapping.
- **Code fix**:
```dart
// Line 419
label: Text(
  _submitting ? 'Validando...' : 'Continuar',
  textAlign: TextAlign.center,
),
```
And for `DropdownButtonFormField` items (line 341), remove `maxLines: 1` and `overflow: TextOverflow.ellipsis` in the menu items (and use `selectedItemBuilder` if single-line alignment is only desired for the closed button).

#### 6. Automated accessibility tests do not cover MFA step, error states, or `>= 1.5x` text scaling
- **File**: [widget_test.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L51-L119)
- **Category**: Automated accessibility testing
- **Defect**: `widget_test.dart` runs `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` on `AdminLoginScreen` in its initial desktop light state, but never triggers the MFA step (`_mfaStep = true`), validation/login error states, or tap-target/layout checks at `textScale >= 1.5` or in dark mode.
- **Code fix**: Add a dedicated accessibility test in `03_PAINEL_ADMINISTRATIVO/test/admin_login_a11y_test.dart`:
```dart
testWidgets('AdminLoginScreen A11y: error and MFA states', (tester) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.pumpWidget(_buildAdminHarness(
      screen: const AdminLoginScreen(),
      theme: AppTheme.light,
      size: const Size(390, 844),
      textScale: 2.0,
    ));
    await tester.pumpAndSettle();

    // Trigger MFA step
    await tester.tap(find.widgetWithText(FilledButton, 'Continuar'));
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  } finally {
    handle.dispose();
  }
});
```

---

### Low

#### 7. Missing `AutofillGroup` and `autofillHints` on login and MFA fields
- **File**: [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L267-L282) and [L310-L397](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L310-L397)
- **Category**: Focus and keyboard navigation / Input assistance (WCAG 1.3.5 Identify Input Purpose)
- **Defect**: Email, password, and MFA fields do not specify `autofillHints` (`AutofillHints.email`, `AutofillHints.password`, `AutofillHints.oneTimeCode`) or `AutofillGroup`, reducing support for assistive password managers and OS autofill.
- **Code fix**: Wrap the `Form` in `AutofillGroup` and add `autofillHints: const [AutofillHints.email]` (line 354), `autofillHints: const [AutofillHints.password]` (line 370), and `autofillHints: const [AutofillHints.oneTimeCode]` (line 267).

#### 8. Decorative icons not explicitly wrapped in `ExcludeSemantics`
- **File**: [admin_login_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/auth/presentation/admin_login_screen.dart#L156-L168) (mobile brand icon) and [app_badges.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart#L211-L215)
- **Category**: Semantics and screen readers
- **Defect**: Decorative icons omit `semanticLabel` (so Flutter already excludes them), but wrapping purely decorative icon containers (such as the `46x46` brand badge at lines 156-168) in `ExcludeSemantics` makes the intent explicit.
- **Code fix**:
```dart
ExcludeSemantics(
  child: Container(
    width: 46,
    height: 46,
    decoration: BoxDecoration(
      color: primary,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Icon(
      LucideIcons.building2,
      color: Colors.white,
      size: 24,
    ),
  ),
),
```

---

## Category Checklist Summary

| Category | Status | Notes |
| --- | --- | --- |
| 1. Semantics & screen readers | Needs fixes | Missing `liveRegion: true` on errors; missing `Semantics(header: true)` on headings. |
| 2. Tap targets | Pass | All buttons (`FilledButton`, `TextButton`, `IconButton`) and inputs meet `>= 48x48` dp via `AppTheme`. |
| 3. Visual & color contrast | Needs fixes | Light/dark token contrast passes AA; MFA error relies on color alone without icon/prefix. |
| 4. Text scaling | Needs fixes | No `textScaleFactor` override and scrollable layout works, but `maxLines: 1` truncates button/dropdown text. |
| 5. Focus & keyboard navigation | Needs fixes | `unfocus()` drops focus on failed login; missing `autofillHints`. |
| 6. Automated a11y testing | Needs fixes | `widget_test.dart` tests initial state only; MFA, error states, and `2.0x` text scale are untested. |
