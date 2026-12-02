# Accessibility (a11y) Audit Report — `AuthScreen`

- **Target:** [`auth_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart) (`AuthScreen`)
- **Directly rendered sub-widgets & theme/test files inspected:**
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
  - [`zela_brand.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_brand.dart) (`ZelaLogoMark`)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) (`AppColors`, `AppBrandTokens`)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart) (`AppTheme`)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart)

## Summary

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 3 |
| Medium | 3 |
| Low | 2 |

Overall, `AuthScreen` has strong tap-target sizing (48dp+ across buttons, `IconButton`, `TextButton`, `CheckboxListTile`, and `AppPressable`), WCAG AA-compliant color contrast in both Light and Dark themes, keyboard focus highlights, and an automated a11y test gate for the default login mode. The main gaps are missing `liveRegion` semantics on the error banner, missing `selected` semantics and `maxLines: 1` truncation on the segmented mode switcher, and incomplete automated a11y test coverage for the register, OTP verification, password recovery, and error states.

---

## Findings by Severity

### Critical

None.

---

### High

#### 1. `_ErrorBanner` is not a semantic `liveRegion` (WCAG 4.1.3 Status Messages)
- **File:** [`auth_screen.dart#L591-L621`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L591-L621) (rendered at [`auth_screen.dart#L158-L161`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L158-L161))
- **Defect:** When `_submitLogin`, `_submitRegister`, or `_submitOtp` fails, `_errorMsg` is updated via `setState` and `_ErrorBanner` is inserted into the tree. Because `_ErrorBanner` is a plain `Container` without `Semantics(container: true, liveRegion: true)`, screen readers (TalkBack / VoiceOver) do not automatically announce the error message. Additionally, the alert icon and text are separate semantic nodes.
- **Concrete Code Fix:**
```dart
class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Erro: $message',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tokens.dangerBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tokens.danger.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.triangleAlert, size: 18, color: tokens.danger),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: tokens.danger, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

#### 2. `_SegmentButton` does not expose `selected` state to screen readers (WCAG 4.1.2 Name, Role, Value)
- **Files:** [`auth_screen.dart#L537-L589`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L537-L589), [`app_pressable.dart#L77-L81`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L77-L81)
- **Defect:** `_SegmentButton` delegates semantics to `AppPressable`, which sets `Semantics(button: true, enabled: isInteractive, label: widget.semanticLabel)` without a `selected` or `inMutuallyExclusiveGroup` flag. Screen reader users cannot tell whether "Já tenho conta" or "Criar conta" is currently active.
- **Concrete Code Fix:** Add an optional `bool? selected` (and `bool inMutuallyExclusiveGroup = false`) parameter to `AppPressable`, forward it to `Semantics`, and pass `selected: selected` from `_SegmentButton`:
```dart
// In app_pressable.dart
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.onTap,
    required this.semanticLabel,
    required this.child,
    this.haptic = true,
    this.enabled = true,
    this.selected,
    this.inMutuallyExclusiveGroup = false,
    this.borderRadius = 12,
    this.minSize = 48,
    this.excludeChildSemantics = true,
    this.focusNode,
    this.autofocus = false,
  });
  // ...
  final bool? selected;
  final bool inMutuallyExclusiveGroup;
}

// Inside _AppPressableState.build:
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: isInteractive,
        selected: widget.selected,
        inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
        label: widget.semanticLabel,
        // ...
```
```dart
// In auth_screen.dart (_SegmentButton.build):
    return AppPressable(
      onTap: onTap,
      semanticLabel: label,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      minSize: 48,
      // ...
```

#### 3. `_SegmentButton` truncates text at large system text scales (WCAG 1.4.4 Resize Text)
- **File:** [`auth_screen.dart#L574-L578`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L574-L578)
- **Defect:** `_SegmentButton` constrains the label with `maxLines: 1` and `overflow: TextOverflow.ellipsis` inside an `Expanded` `Row`. At high system text scale factors (e.g., `2.0x`) on narrow viewports (360–390dp), `"Já tenho conta"` and `"Criar conta"` will be clipped with an ellipsis.
- **Concrete Code Fix:** Allow wrapping instead of single-line ellipsis truncation:
```dart
        child: Text(
          label,
          maxLines: 2,
          softWrap: true,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : tokens.textSecondary,
              ),
        ),
```

---

### Medium

#### 4. Automated a11y test gate only covers the default `login` mode
- **File:** [`widget_test.dart#L147-L153`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L147-L153)
- **Defect:** `_verifyScreen` runs `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, and `1.3x`/`2.0x` text scaling on `const AuthScreen()`, which only exercises `_AuthViewMode.login`. The `register` (`AuthScreen(initialRegister: true)`), `verifyPhone`, `forgotPassword`, and `_ErrorBanner` states are not covered by automated accessibility checks.
- **Concrete Code Fix:** Add widget test coverage in `widget_test.dart` for `AuthScreen(initialRegister: true)` and interactive transitions to `forgotPassword` / error banner states:
```dart
  testWidgets('Visual & A11y Gate: Cadastro Cidadão', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_auth_register',
      captureGoldens: false,
      builder: () => const AuthScreen(initialRegister: true),
    );
  });
```

#### 5. `_buildForgotPasswordForm` lacks `onFieldSubmitted` for keyboard submission (WCAG 2.1.1 Keyboard)
- **File:** [`auth_screen.dart#L502-L525`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L502-L525)
- **Defect:** Unlike `_buildLoginForm`, `_buildRegisterForm`, and `_buildVerifyPhoneForm`, the `TextFormField` in `_buildForgotPasswordForm` sets `textInputAction: TextInputAction.done` without an `onFieldSubmitted` callback, so pressing Enter/Done on a hardware or software keyboard does not trigger the recovery action.
- **Concrete Code Fix:** Extract `_submitForgotPassword()` and wire it to both `onFieldSubmitted` and `FilledButton.onPressed`:
```dart
  void _submitForgotPassword() {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Instruções enviadas ao seu contato cadastrado.'),
      ),
    );
    setState(() => _mode = _AuthViewMode.login);
  }
```
```dart
          TextFormField(
            controller: _identifierCtrl,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitForgotPassword(),
            decoration: const InputDecoration(
              labelText: 'Telefone ou e-mail cadastrado',
              hintText: 'nome@exemplo.com.br',
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _submitForgotPassword,
            child: const Text('Enviar código de recuperação'),
          ),
```

#### 6. `ZelaLogoMark` enforces `maxLines: 1` with ellipsis on brand text
- **File:** [`zela_brand.dart#L48-L71`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_brand.dart#L48-L71)
- **Defect:** `ZelaLogoMark` renders `'ZelaCidade'` and `'ITAPERUNA • RJ'` with `maxLines: 1, overflow: TextOverflow.ellipsis`. Under large system text scaling (`2.0x`), the text can be truncated visually (though the outer `Semantics(label: 'ZelaCidade Itaperuna RJ')` still preserves the full label for screen readers).
- **Concrete Code Fix:** Remove `maxLines: 1` / `overflow: TextOverflow.ellipsis` or allow `maxLines: 2` with `softWrap: true` so the text wraps instead of clipping at high text scales.

---

### Low

#### 7. Section headings inside auth cards lack `header` semantic trait (WCAG 1.3.1 Info and Relationships)
- **File:** [`auth_screen.dart#L225-L228`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L225-L228), [`#L325-L328`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L325-L328), [`#L454-L457`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L454-L457), [`#L492-L495`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L492-L495)
- **Defect:** The `headlineSmall` titles (`'Acesse seus protocolos'`, `'Cadastro rápido do morador'`, `'Confirme seu celular'`, `'Recuperação segura de acesso'`) are not marked with `Semantics(header: true)`, preventing screen reader users from jumping directly to the form heading by heading navigation.
- **Concrete Code Fix:** Wrap each heading `Text` in `Semantics(header: true, child: Text(...))`.

#### 8. Mode switching does not reset form validation state or clear shared password state
- **File:** [`auth_screen.dart#L196-L210`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L196-L210), [`#L276-L279`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L276-L279), [`#L528`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/auth/presentation/auth_screen.dart#L528)
- **Defect:** Switching between `_AuthViewMode` values via `setState` does not call `_formKey.currentState?.reset()`, so validation errors from one mode can linger or re-appear unexpectedly, and `_passwordCtrl` (pre-filled with `'123456'` for demo login) is shared with the registration form.
- **Concrete Code Fix:** Call `_formKey.currentState?.reset()` when switching `_mode`, and use a dedicated controller (or clear `_passwordCtrl` when entering `_AuthViewMode.register`).

---

## Category Checklist Summary

1. **Semantics & screen readers:** `AppBar`, `TextFormField` labels/tooltips, `CheckboxListTile`, and `ZelaLogoMark` are well-labeled. Missing `liveRegion: true` on `_ErrorBanner` (High), missing `selected` state on `_SegmentButton`/`AppPressable` (High), and missing `header: true` on card titles (Low).
2. **Tap targets:** All interactive controls (`AppPressable` `minSize: 48`, `IconButton`, `FilledButton`, `OutlinedButton`, `TextButton` `minimumSize: Size(48, 48)`, `CheckboxListTile`) meet Android 48x48dp and iOS 44x44pt guidelines.
3. **Visual & color contrast:** All verified text/surface pairs in `AppColors` / `AppBrandTokens` exceed 4.5:1 in both Light and Dark themes (e.g., `#0D47A1` on `#FFFFFF` = 8.63:1, `#60A5FA` on `#131A2A` = 6.83:1, `#B91C1C` on `#FEF2F2` = 5.98:1, `#F87171` on `#450A0A` = 5.85:1). `_ErrorBanner` pairs color with an alert icon and text.
4. **Text scaling:** Main body uses `SingleChildScrollView`, avoiding vertical overflow. `_SegmentButton` (High) and `ZelaLogoMark` (Medium) use `maxLines: 1` + `TextOverflow.ellipsis`, risking truncation at `2.0x` scale.
5. **Focus & keyboard navigation:** `AppPressable` uses `FocusableActionDetector` with Enter/Space and focus rings; theme buttons have focus borders. `_buildForgotPasswordForm` lacks `onFieldSubmitted` (Medium), and mode switching does not reset form state (Low).
6. **Automated accessibility testing:** `widget_test.dart` runs all four `meetsGuideline(...)` checks in Light & Dark modes plus `1.3x`/`2.0x` scaling for `AuthScreen()` (login mode), but does not cover `register`, `verifyPhone`, `forgotPassword`, or error states (Medium).
