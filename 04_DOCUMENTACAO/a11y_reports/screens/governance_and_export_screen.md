# Accessibility (a11y) Audit Report — `GovernanceAndExportScreen`

- **Target:** [`governance_and_export_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/governance/presentation/governance_and_export_screen.dart) (`GovernanceAndExportScreen`)
- **Direct sub-widgets & theme/test files inspected:**
  - [`admin_page_header.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/core/widgets/admin_page_header.dart) (`AdminPageHeader`)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart) (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) & [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart)

---

## Executive Summary

| Severity | Count |
| --- | ---: |
| Critical | 0 |
| High | 0 |
| Medium | 3 |
| Low | 2 |

`GovernanceAndExportScreen` has a strong accessibility baseline: it uses `Title` for the web/app title, `AdminPageHeader` with `Semantics(header: true)`, `FilledButton.icon` with `minimumSize: Size(48, 50)` from `AppTheme`, WCAG AA/AAA-compliant `AppBrandTokens` in both light and dark themes, non-color-only status indicators, and `Wrap` for responsive text scaling. The remaining issues are medium- and low-severity semantics, dialog sizing, and automated test coverage gaps.

---

## Findings by Severity

### Critical
*No critical issues found.*

### High
*No high-severity issues found.*

### Medium

#### 1. Missing `MergeSemantics` on audit log `AppCard` items
- **File:** [`governance_and_export_screen.dart#L160-L237`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/governance/presentation/governance_and_export_screen.dart#L160-L237)
- **Category:** Semantics and screen readers
- **Defect:** Each audit log `AppCard` renders four independent `Text` widgets (`log.action`, `'${log.entityName} (${log.entityId})'`, `log.summary`, and `'Por ${log.actorName} em ...'`). Without `MergeSemantics`, screen readers (TalkBack, VoiceOver, NVDA) require four separate swipes/focus steps per log entry instead of announcing the record as a single cohesive item.
- **Concrete Fix:**
```dart
AppCard(
  padding: const EdgeInsets.all(14),
  child: MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: tokens.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              LucideIcons.shieldCheck,
              size: 17,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ... existing Wrap, summary, and actor/date Text widgets ...
            ],
          ),
        ),
      ],
    ),
  ),
),
```

#### 2. Section heading `'Registro de Auditoria do Sistema'` lacks `Semantics(header: true)`
- **File:** [`governance_and_export_screen.dart#L137-L140`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/governance/presentation/governance_and_export_screen.dart#L137-L140)
- **Category:** Semantics and screen readers
- **Defect:** Unlike `AdminPageHeader`, `AppEmptyState`, and `AppErrorView`, the section heading `'Registro de Auditoria do Sistema'` is a plain `Text` without `Semantics(header: true)`. Screen reader users navigating by headings (WCAG 1.3.1 / 2.4.6) cannot jump directly to the audit log section.
- **Concrete Fix:**
```dart
Semantics(
  header: true,
  child: Text(
    'Registro de Auditoria do Sistema',
    style: Theme.of(context).textTheme.titleLarge,
  ),
),
```

#### 3. Incomplete automated accessibility test coverage for `GovernanceAndExportScreen`
- **File:** [`widget_test.dart#L63`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L63), [`widget_test.dart#L84-L113`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L84-L113)
- **Category:** Automated accessibility testing
- **Defect:**
  1. In `widget_test.dart`, the Dark (`1280x820`) and Mobile (`390x844`, `textScale: 1.3`) passes only run `textContrastGuideline`, omitting `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline`.
  2. The CSV preview `AlertDialog` (`_previewAndCopyCsv`), `AppErrorView`, `AppEmptyState`, and `2.0x` text scaling (WCAG 1.4.4) are not exercised against `meetsGuideline(...)`.
- **Concrete Fix:**
```dart
// Inside the Mobile 1.3x block in widget_test.dart (lines 112-113):
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

// Additional focused test for the CSV export dialog and 2.0x scaling:
testWidgets('GovernanceAndExportScreen CSV dialog meets a11y guidelines', (tester) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      _buildAdminHarness(
        screen: const GovernanceAndExportScreen(),
        theme: AppTheme.light,
        size: const Size(390, 844),
        textScale: 2.0,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('Exportar CSV'));
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  } finally {
    await tester.binding.setSurfaceSize(null);
    handle.dispose();
  }
});
```

---

### Low

#### 4. Decorative status banner icon not explicitly excluded from semantics
- **File:** [`governance_and_export_screen.dart#L106-L114`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/governance/presentation/governance_and_export_screen.dart#L106-L114)
- **Category:** Semantics and screen readers
- **Defect:** The `LucideIcons.circleCheck` / `LucideIcons.info` icon in the Supabase connection banner is purely decorative because the adjacent title (`'Conectado ao Supabase...'` / `'Modo Piloto Local Ativo...'`) already conveys the state. Wrapping it in `ExcludeSemantics` makes the intent explicit.
- **Concrete Fix:**
```dart
ExcludeSemantics(
  child: Icon(
    repo.isRemoteSupabase
        ? LucideIcons.circleCheck
        : LucideIcons.info,
    size: 18,
    color: repo.isRemoteSupabase
        ? tokens.success
        : Theme.of(context).colorScheme.primary,
  ),
),
```

#### 5. Fixed `SizedBox(width: 620)` in CSV preview `AlertDialog`
- **File:** [`governance_and_export_screen.dart#L37-L44`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/governance/presentation/governance_and_export_screen.dart#L37-L44)
- **Category:** Text scaling
- **Defect:** `AlertDialog.content` wraps the `SelectableText` in `SizedBox(width: 620)`. Although `Dialog` constrains its maximum width to the viewport, using `ConstrainedBox(constraints: BoxConstraints(maxWidth: 620))` is safer and more idiomatic across narrow mobile viewports and large text scales.
- **Concrete Fix:**
```dart
content: ConstrainedBox(
  constraints: const BoxConstraints(maxWidth: 620),
  child: SingleChildScrollView(
    child: SelectableText(
      csv,
      style: Theme.of(ctx).textTheme.bodySmall?.tabular,
    ),
  ),
),
```

---

## Checklist Summary Across All 6 Categories

| Category | Status | Notes |
| --- | --- | --- |
| 1. Semantics and screen readers | Needs improvement | Missing `MergeSemantics` on audit log cards; missing `Semantics(header: true)` on section title; decorative icons not wrapped in `ExcludeSemantics`. |
| 2. Tap targets | Pass | `FilledButton.icon` and dialog `FilledButton` inherit `minimumSize: Size(48, 50)` from `AppTheme`. |
| 3. Visual and color contrast | Pass | Light & dark `AppBrandTokens` pairs (`textPrimary`/`textSecondary`/`primary` on `civicTint`, `successBg`, `surfaceElevated`, `primarySoft`) all exceed 4.5:1; status banner pairs color with icon + text. |
| 4. Text scaling | Minor note | Main layout uses `Expanded` and `Wrap` cleanly; dialog `SizedBox(width: 620)` should be `ConstrainedBox(maxWidth: 620)`. |
| 5. Focus and keyboard navigation | Pass | Standard focusable `FilledButton` with theme focus ring, `SelectableText` in dialog, and `ListView` scrolling; no custom gesture detectors or overlaid FABs. |
| 6. Automated a11y testing | Needs improvement | `widget_test.dart` runs all 4 guidelines on Desktop Light, but skips tap-target/label guidelines on Mobile `1.3x` and does not test the CSV dialog or `2.0x` text scale. |
