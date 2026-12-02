# Accessibility (a11y) Audit Report — `ProfileScreen`

- **Target file**: [`profile_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart)
- **Supporting files inspected**:
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart)

---

## Summary

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 2 |
| Medium | 3 |
| Low | 1 |

### Passing Checks
- **Tap Targets**: All interactive controls (`FilledButton`, `OutlinedButton`, `IconButton`, `SwitchListTile`, `ListTile`, dialog `TextButton`) meet or exceed 48×48 logical pixels via `AppTheme` (`minimumSize: Size(48, 48)` / `Size(48, 50)`) and standard `VisualDensity`.
- **Visual & Color Contrast (Light & Dark)**:
  - `CircleAvatar` initial (`AppColors.lightPrimary` `#0D47A1` on `lightPrimarySoft` `#E3F2FD` ≈ 7.68:1; `darkPrimary` `#60A5FA` on `darkPrimarySoft` `#172554` ≈ 6.02:1).
  - Danger LGPD action (`AppColors.danger` `#B91C1C` on `#FFFFFF` ≈ 6.25:1; `dangerDark` `#F87171` on `darkSurface` `#131A2A` ≈ 6.06:1), and it pairs color with both `LucideIcons.trash2` and explicit label text.
  - `Switch` unselected thumb (`controlOutline`) vs track (`surfaceContainerHighest`) meets ≥ 3:1 UI component contrast in both themes (~4.22:1 light, ~5.48:1 dark).
- **Live Feedback**: Profile update and LGPD confirmation feedback use `ScaffoldMessenger.showSnackBar`, which provides built-in `liveRegion` semantics.

---

## Findings

### High

#### 1. Non-scrollable modal bottom sheet risks vertical overflow and clipping under text scaling / keyboard open
- **Category**: Text scaling (WCAG 1.4.4 Resize Text)
- **Location**: [`profile_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart#L42-L114)
- **Defect**: `_openEditProfileSheet` passes a `Padding` + `Form` + `Column(mainAxisSize: MainAxisSize.min)` directly to `showModalBottomSheet` without a `SingleChildScrollView`. When the system text scale factor is increased (e.g., 1.5×–2.0×), the soft keyboard is open (`MediaQuery.viewInsetsOf(ctx).bottom`), or multiple field validation errors are displayed simultaneously, the `Column` can overflow vertically (`RenderFlex overflowed`) and clip the form fields or the `"Salvar alterações"` button.
- **Concrete Fix**:
```dart
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ... existing form fields and submit button
              ],
            ),
          ),
        ),
      ),
    );
```

#### 2. `ProfileScreen` is missing from automated accessibility & text-scaling widget tests
- **Category**: Automated accessibility testing
- **Location**: [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L133-L186)
- **Defect**: The app's `Visual & A11y Gate` suite (`_verifyScreen`) tests 6 other screens against `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, and `textScale: 1.3` / `2.0`, but `ProfileScreen` (both guest `session == null` and authenticated `session != null` states, as well as the edit profile bottom sheet) is not tested at all.
- **Concrete Fix**: Add `ProfileScreen` coverage to `01_APLICATIVO_CIDADAO/test/widget_test.dart`:
```dart
import 'package:zela_cidadao/features/profile/presentation/profile_screen.dart';

// Inside main():
  testWidgets('Visual & A11y Gate: Perfil e Configurações', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_profile',
      builder: () => const ProfileScreen(),
      captureGoldens: false,
    );
  });
```
*(Also add a focused test that opens `_openEditProfileSheet` at `textScale: 2.0` and verifies `meetsGuideline` and `tester.takeException() == null`.)*

---

### Medium

#### 3. Section headings and bottom sheet title lack `Semantics(header: true)`
- **Category**: Semantics and screen readers (WCAG 1.3.1 Info and Relationships, 2.4.10 Section Headings)
- **Location**: [`profile_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart#L59-L62), [`L283-L286`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart#L283-L286), [`L325-L328`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart#L325-L328), [`L363-L366`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart#L363-L366)
- **Defect**: Section labels (`'Aparência e conectividade'`, `'Preferências de notificação'`, `'Privacidade, LGPD e suporte'`) and the modal title (`'Editar dados pessoais'`) are rendered as plain `Text` widgets. Screen reader users (TalkBack / VoiceOver) cannot jump between sections using heading navigation.
- **Concrete Fix**: Wrap each heading in `Semantics(header: true, ...)`:
```dart
Semantics(
  header: true,
  child: Text(
    'Aparência e conectividade',
    style: Theme.of(context).textTheme.titleSmall,
  ),
),
```
*(Apply the same pattern to `'Editar dados pessoais'`, `'Preferências de notificação'`, and `'Privacidade, LGPD e suporte'`.)*

#### 4. Decorative avatar initial is announced by screen readers and user identity fields are ungrouped
- **Category**: Semantics and screen readers (WCAG 1.1.1 Non-text Content, 1.3.1 Info and Relationships)
- **Location**: [`profile_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart#L234-L273)
- **Defect**: `CircleAvatar` renders a single uppercase letter (`session.fullName[0].toUpperCase()` or `'C'`) that is purely visual/decorative, yet screen readers announce it as an isolated letter before the user's name. Meanwhile, the name, phone, and email are read as three separate focus stops.
- **Concrete Fix**: Exclude the decorative avatar from semantics and merge the user identity text column:
```dart
ExcludeSemantics(
  child: CircleAvatar(
    radius: 26,
    backgroundColor: tokens.primarySoft,
    child: Text(
      session.fullName.isNotEmpty
          ? session.fullName[0].toUpperCase()
          : 'C',
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
    ),
  ),
),
const SizedBox(width: 14),
Expanded(
  child: MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          session.fullName,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          AppFormatters.formatPhoneBr(session.phone),
          style: Theme.of(context).textTheme.bodySmall?.tabular,
        ),
        Text(
          session.email.orPlaceholder('Sem e-mail'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  ),
),
```

#### 5. Email `TextFormField` sets `TextInputAction.done` without `onFieldSubmitted`
- **Category**: Focus and keyboard navigation (WCAG 2.1.1 Keyboard)
- **Location**: [`profile_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart#L88-L109)
- **Defect**: The last input field (`emailCtrl`) configures `textInputAction: TextInputAction.done` but does not provide `onFieldSubmitted`. Pressing Enter/Done on a hardware keyboard or IME action button only closes the keyboard instead of validating and submitting the form.
- **Concrete Fix**: Extract a local `submit()` helper and wire it to both `onFieldSubmitted` and `FilledButton.onPressed`:
```dart
void submit() {
  if (formKey.currentState?.validate() ?? false) {
    Navigator.of(ctx).pop(true);
  }
}

// On email TextFormField:
TextFormField(
  controller: emailCtrl,
  keyboardType: TextInputType.emailAddress,
  textInputAction: TextInputAction.done,
  onFieldSubmitted: (_) => submit(),
  decoration: const InputDecoration(labelText: 'E-mail'),
  // ...
),
// On FilledButton:
FilledButton(
  onPressed: submit,
  child: const Text('Salvar alterações'),
),
```

---

### Low

#### 6. Authenticated profile header `Row` uses default center cross-axis alignment under large text scaling
- **Category**: Text scaling
- **Location**: [`profile_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/profile_screen.dart#L232-L280)
- **Defect**: The authenticated profile `Row` uses default `CrossAxisAlignment.center`. Under `2.0×` text scaling on narrow mobile viewports (~360–390dp), long names or unbroken email addresses wrap into multiple lines, drifting the avatar and `"Editar dados pessoais"` `IconButton` away from the top of the card.
- **Concrete Fix**: Set `crossAxisAlignment: CrossAxisAlignment.start` on the `Row` (line 232) so the avatar and edit button remain consistently anchored at the top.
