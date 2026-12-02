# Accessibility (a11y) Audit Report — `HelpAndLegalScreen`

**Target:** [`help_and_legal_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/help_and_legal_screen.dart)  
**Sub-widgets & Theme Inspected:**
- [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
- [`formatters.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/utils/formatters.dart) (`edgeToEdgeScrollPadding`, `applySafeTextScaler`)
- [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) (`AppColors`, `AppBrandTokens`)
- [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart) (`AppTheme.light`, `AppTheme.dark`)
- [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart) (`AppTypography`)
- [`main.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/main.dart) (`applySafeTextScaler`)
- [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart)

---

## Summary by Severity

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 2 |
| Medium | 2 |
| Low | 2 |

---

## Findings

### High

#### 1. Non-scrollable `TabBar` risks text clipping/overflow at 200% text scale and uses 46dp default `Tab` height
- **File:** [`help_and_legal_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/help_and_legal_screen.dart#L47-L54) (lines 47–54)
- **Category:** Text scaling (WCAG 1.4.4) & Tap targets (`androidTapTargetGuideline`)
- **Defect:** `TabBar` does not set `isScrollable: true`. On a standard 390px mobile viewport, the three tabs (`'Ajuda & Contato'`, `'Termos de Uso'`, `'Privacidade LGPD'`) are squeezed into equal ~130px columns. At `2.0x` text scale (supported by `applySafeTextScaler` in `main.dart`), multi-word tab labels wrap onto multiple lines inside the fixed-height `TabBar`, causing vertical clipping or `RenderFlex` overflow. Additionally, Flutter's default `Tab` height (`_kTabHeight = 46.0`) is below Android's 48dp minimum tap target guideline.
- **Code Fix:**
```dart
bottom: TabBar(
  controller: _tabController,
  isScrollable: true,
  tabAlignment: TabAlignment.start,
  tabs: const [
    Tab(height: 48, text: 'Ajuda & Contato'),
    Tab(height: 48, text: 'Termos de Uso'),
    Tab(height: 48, text: 'Privacidade LGPD'),
  ],
),
```

#### 2. Missing automated accessibility tests for `HelpAndLegalScreen`
- **File:** [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L133-L186) (lines 133–186)
- **Category:** Automated accessibility testing
- **Defect:** `01_APLICATIVO_CIDADAO/test/widget_test.dart` runs `_verifyScreen` (checking `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline` in both Light and Dark themes, plus `1.3x` and `2.0x` text scales) on several screens, but `HelpAndLegalScreen` is completely absent from the test suite.
- **Code Fix:**
```dart
import 'package:zela_cidadao/features/profile/presentation/help_and_legal_screen.dart';

// Inside main():
testWidgets('Visual & A11y Gate: Ajuda e Documentos Legais', (tester) async {
  await _verifyScreen(
    tester: tester,
    name: 'citizen_help_legal',
    builder: () => const HelpAndLegalScreen(),
    captureGoldens: false,
  );
});
```

---

### Medium

#### 3. Section and legal document headings lack semantic `header` traits
- **File:** [`help_and_legal_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/help_and_legal_screen.dart#L115-L118) (lines 115–118, 175–178, 203–206)
- **Category:** Semantics and screen readers (WCAG 1.3.1, 2.4.6)
- **Defect:** `'Fale conosco'` (line 115), `'Termos de Uso — ZelaCidade (v1.0)'` (line 175), and `'Aviso de Privacidade e LGPD (Lei nº 13.709/2018)'` (line 203) are rendered as plain `Text` widgets without `Semantics(header: true)`. Screen reader users cannot navigate directly between sections using heading navigation.
- **Code Fix:**
```dart
// Line 115:
Semantics(
  header: true,
  child: Text(
    'Fale conosco',
    style: Theme.of(context).textTheme.titleMedium,
  ),
),

// Line 175 (and similarly line 203):
Semantics(
  header: true,
  child: Text(
    'Termos de Uso — ZelaCidade (v1.0)',
    style: Theme.of(context).textTheme.titleMedium,
  ),
),
```

#### 4. Form validation error drops focus instead of returning focus to the invalid `TextField`
- **File:** [`help_and_legal_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/help_and_legal_screen.dart#L120-L145) (lines 120–145)
- **Category:** Focus and keyboard navigation / Semantics (WCAG 3.3.1, 2.4.3)
- **Defect:** Pressing `'Enviar mensagem'` unconditionally calls `FocusManager.instance.primaryFocus?.unfocus()` on line 137 before validating `_contactCtrl.text`. When validation fails, focus is cleared rather than moved to the `TextField` showing `_contactError`, leaving keyboard and screen reader users without focus on the erroneous field.
- **Code Fix:**
```dart
// In _HelpAndLegalScreenState:
final _contactFocusNode = FocusNode();

@override
void dispose() {
  _tabController.dispose();
  _contactCtrl.dispose();
  _contactFocusNode.dispose();
  super.dispose();
}

// On TextField (line 120):
TextField(
  controller: _contactCtrl,
  focusNode: _contactFocusNode,
  maxLines: 3,
  // ...
),

// In FilledButton.icon onPressed (line 136):
onPressed: () {
  if (_contactCtrl.text.trim().length < 5) {
    HapticFeedback.heavyImpact();
    setState(
      () => _contactError = 'Escreva sua mensagem (mínimo 5 caracteres).',
    );
    _contactFocusNode.requestFocus();
    return;
  }
  FocusManager.instance.primaryFocus?.unfocus();
  HapticFeedback.mediumImpact();
  // ...
},
```

---

### Low

#### 5. Terms and Privacy headings use hardcoded `TextStyle` instead of theme typography
- **File:** [`help_and_legal_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/help_and_legal_screen.dart#L177) (lines 177, 205)
- **Category:** Visual and color contrast / Text scaling
- **Defect:** Lines 177 and 205 use `const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)` without a color, inheriting `bodyMedium` (`tokens.textSecondary`) instead of `tokens.textPrimary`. While `tokens.textSecondary` passes WCAG AA contrast (`#475569` on `#FFFFFF` ≈ 7.6:1; `#CBD5E1` on `#131A2A` ≈ 11.3:1), using `Theme.of(context).textTheme.titleMedium` matches `'Fale conosco'` (line 117) and applies the higher-contrast `tokens.textPrimary`.
- **Code Fix:** Remove `const` from `children:` in `_buildTermsTab` and `_buildPrivacyTab`, and use `style: Theme.of(context).textTheme.titleMedium` on both headings (combined with Fix #3).

#### 6. Emergency warning banner could explicitly convey alert semantics
- **File:** [`help_and_legal_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/profile/presentation/help_and_legal_screen.dart#L74-L93) (lines 74–93)
- **Category:** Semantics and screen readers
- **Defect:** `Icon(LucideIcons.triangleAlert)` omits `semanticLabel`, so screen readers skip the icon and read only the text. Adding a concise `semanticLabel` (e.g., `'Aviso importante'`) and wrapping the `Row` in `MergeSemantics` ensures the warning context is announced together with the message.
- **Code Fix:**
```dart
AppCard(
  backgroundColor: context.tokens.warningBg,
  borderColor: context.tokens.warning.withValues(alpha: 0.3),
  child: MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          LucideIcons.triangleAlert,
          size: 18,
          color: context.tokens.warning,
          semanticLabel: 'Aviso importante:',
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'A ZelaCidade não é canal de emergência. Em risco imediato, ligue para 190 (Polícia), 192 (SAMU), 193 (Bombeiros) ou 199 (Defesa Civil).',
          ),
        ),
      ],
    ),
  ),
),
```

---

## Passing Checks
- **Color Contrast (Light & Dark):** All token pairs used on this screen (`warning` `#B45309` on `warningBg` `#FFFBEB` ≈ 4.84:1; `textSecondary` `#475569` on `#FFFBEB` ≈ 7.31:1; `darkTextSecondary` `#CBD5E1` on `warningDarkBg` `#451A03` ≈ 10.13:1; `primary` on `canvas` > 7.8:1) meet WCAG AA contrast guidelines, and the emergency banner pairs color with an icon and text.
- **Interactive Controls:** `FilledButton.icon` (`minimumSize: Size(48, 50)`), `TextField` (`maxLines: 3`), and `ExpansionTile` (`_FaqItem`, without `MergeSemantics`) meet tap target and semantic labeling requirements.
- **Text Scaling in Body:** `ListView` + `Expanded` in the warning `Row` and `ExpansionTile` titles wrap cleanly without hardcoded text container heights or `textScaleFactor` overrides.
