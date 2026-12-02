# Accessibility (a11y) Audit Report — `OccurrenceDetailScreen`

- **Target file:** [`occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/occurrence_detail_screen.dart)
- **Directly rendered sub-widgets & theme/test files inspected:**
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart) (`OccurrenceStatusBadge`, `PriorityBadge`, `InstitutionalBanner`)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart) (`AppAttachmentPreview`)
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
  - [`occurrence_timeline.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/occurrence_timeline.dart) (`OccurrenceTimelineView`)
  - [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart) (`ZelaMapCanvas`)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart) (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) (`AppColors`, `AppBrandTokens`)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart) (`AppTheme`)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart)

---

## Summary of Findings

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 2 |
| Medium | 5 |
| Low | 2 |

---

## High

### [H1] Bottom sheets (`_openComplementSheet` and `_openEvaluationSheet`) are not scrollable
- **File:** [`occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/occurrence_detail_screen.dart#L37-L243)
- **Lines:** `37–120`, `155–243`
- **Category:** Text scaling (WCAG 1.4.4 Resize Text / 1.4.10 Reflow)
- **Defect:** Both `showModalBottomSheet` builders return `Padding` containing `Column(mainAxisSize: MainAxisSize.min, ...)` without a `SingleChildScrollView`. When the system text scale factor is increased (e.g. `2.0x`) or when the soft keyboard opens (`autofocus: true` on line 65 in `_openComplementSheet`), the column exceeds the available height and causes a `RenderFlex` vertical overflow.
- **Concrete fix:**
```dart
builder: (ctx) => StatefulBuilder(
  builder: (modalCtx, setModalState) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(modalCtx).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ...
        ],
      ),
    ),
  ),
),
```

---

### [H2] Rating `ChoiceChip`s (`1`–`5`) lack descriptive semantics, may fail 48x48 tap targets on Web/Desktop, and can overflow horizontally
- **File:** [`occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/occurrence_detail_screen.dart#L206-L219)
- **Lines:** `206–219`
- **Category:** Semantics and screen readers (WCAG 1.3.1, 4.1.2), Tap targets (WCAG 2.5.5 / 2.5.8, `androidTapTargetGuideline`), Text scaling (WCAG 1.4.4)
- **Defect:**
  1. Each `ChoiceChip` only has `label: Text('$star')`, so screen readers announce `"1"`, `"2"`, etc. without context (e.g., `"Nota 1 de 5"`).
  2. Placed inside `Row(mainAxisAlignment: MainAxisAlignment.spaceBetween)`, single-digit `ChoiceChip`s can have width `< 44–48 dp` (especially on Web/Desktop where `materialTapTargetSize` defaults to `shrinkWrap`) and cannot wrap to a second line at `2.0x` text scale.
- **Concrete fix:**
```dart
Wrap(
  spacing: 8,
  runSpacing: 8,
  children: [
    for (var star = 1; star <= 5; star++)
      Semantics(
        label: 'Nota $star de 5',
        selected: rating == star,
        button: true,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: ChoiceChip(
              materialTapTargetSize: MaterialTapTargetSize.padded,
              label: Text('$star'),
              selected: rating == star,
              onSelected: (_) {
                HapticFeedback.selectionClick();
                setModalState(() => rating = star);
              },
            ),
          ),
        ),
      ),
  ],
),
```

---

## Medium

### [M1] `DropdownButtonFormField` in `_openReportAbuseDialog` lacks a field label and `isExpanded: true`, and `AlertDialog` is not scrollable
- **File:** [`occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/occurrence_detail_screen.dart#L340-L385)
- **Lines:** `340–385` (dropdown at `345–364`)
- **Category:** Semantics and screen readers (WCAG 1.3.1, 3.3.2), Text scaling (WCAG 1.4.4)
- **Defect:** `DropdownButtonFormField<String>` has no `decoration: InputDecoration(labelText: ...)` for screen readers to announce the purpose of the field. Without `isExpanded: true` and `AlertDialog(scrollable: true)`, long option strings (such as `'Imagem ilegível ou fora de contexto'`) can overflow horizontally or vertically at large text scales.
- **Concrete fix:**
```dart
AlertDialog(
  scrollable: true,
  title: const Text('Sinalizar conteúdo inadequado'),
  content: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: reason,
        decoration: const InputDecoration(
          labelText: 'Motivo da sinalização',
        ),
        items: const [
          // ...
        ],
        onChanged: (v) {
          if (v != null) setDialogState(() => reason = v);
        },
      ),
      // ...
    ],
  ),
  // ...
)
```

---

### [M2] Section headings and modal titles lack `Semantics(header: true)`
- **File:** [`occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/occurrence_detail_screen.dart#L53-L819)
- **Lines:** `53–56`, `171–174`, `640–646`, `771–774`, `794–797`, `816–819`
- **Category:** Semantics and screen readers (WCAG 1.3.1 Info and Relationships)
- **Defect:** While `occ.title` (line 586) is wrapped in `Semantics(header: true)`, the section headings (`'Detalhes da solicitação'`, `'Evidências adicionais'`, `'Localização no mapa'`, `'Comunicações e atualizações'`) and bottom sheet titles (`'Complementar informações'`, `'Avaliar atendimento'`) are plain `Text` widgets, preventing screen reader users from navigating by headings.
- **Concrete fix:**
```dart
Semantics(
  header: true,
  child: Text(
    'Detalhes da solicitação',
    style: Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(fontWeight: FontWeight.w700),
  ),
),
```
Apply the same `Semantics(header: true, child: ...)` wrapper to lines `53`, `171`, `771`, `794`, and `816`.

---

### [M3] Metadata rows (`_DetailMetaRow`), address row, and comment cards are not grouped with `MergeSemantics`
- **File:** [`occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/occurrence_detail_screen.dart#L597-L956)
- **Lines:** `597–611` (address `Row`), `822–854` (comment `AppCard`), `924–956` (`_DetailMetaRow`)
- **Category:** Semantics and screen readers (WCAG 1.3.1)
- **Defect:** Each `_DetailMetaRow` exposes its label and value as separate accessibility nodes, forcing screen reader users to swipe twice per metadata item. Similarly, comment cards expose author/role, timestamp, and body as separate stops.
- **Concrete fix:**
```dart
@override
Widget build(BuildContext context) {
  final tokens = context.tokens;
  return MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ...
      ],
    ),
  );
}
```
Also wrap the non-interactive address `Row` (`597–611`) and each comment `AppCard` (`822–854`) in `MergeSemantics`.

---

### [M4] `OutlinedButton.styleFrom` overrides `AppTheme.outlinedButtonTheme` focus indicator and uses low-contrast `borderSubtle`
- **File:** [`occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/occurrence_detail_screen.dart#L735-L766)
- **Lines:** `735–766`
- **Category:** Focus and keyboard navigation (WCAG 2.4.7 Focus Visible), Visual and color contrast (WCAG 1.4.11 Non-text Contrast)
- **Defect:** `AppTheme.outlinedButtonTheme` ([`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L206-L214)) defines a 2.2px `primary` focus border via `WidgetStateProperty.resolveWith`. Passing `side: BorderSide(color: tokens.borderSubtle, width: 1.2)` to `OutlinedButton.styleFrom` replaces that `WidgetStateProperty` with a static border, eliminating the keyboard focus ring on both `'O problema continua · Reabrir'` and `'Complementar informações'`. Additionally, `tokens.borderSubtle` (`#E2E8F0` in light mode) has ~1.25:1 contrast against `#FFFFFF`.
- **Concrete fix:**
```dart
style: OutlinedButton.styleFrom(
  backgroundColor: tokens.surfaceElevated,
  foregroundColor: tokens.textPrimary,
  minimumSize: const Size(double.infinity, 50),
  shape: const StadiumBorder(),
).copyWith(
  side: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.focused)) {
      return BorderSide(
        color: Theme.of(context).colorScheme.primary,
        width: 2.2,
      );
    }
    return BorderSide(color: tokens.textSecondary, width: 1.2);
  }),
),
```

---

### [M5] Automated accessibility tests do not cover owner state, empty/error states, or modals/dialogs
- **File:** [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L179-L185)
- **Lines:** `179–185`
- **Category:** Automated accessibility testing
- **Defect:** `_verifyScreen` tests `OccurrenceDetailScreen(occurrenceId: 'occ-1')` against `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, and `1.3x`/`2.0x` text scale, but only in the default non-owner state. Owner-only CTAs, `AppEmptyState`, `AppErrorView`, `_openComplementSheet`, `_openEvaluationSheet`, `_openReopenDialog`, and `_openReportAbuseDialog` are never pumped or checked.
- **Concrete fix:** Add widget tests that override `sessionProvider` with the occurrence owner, verify `meetsGuideline(...)` on the owner view, and tap to open `_openComplementSheet`, `_openEvaluationSheet`, and `_openReportAbuseDialog` under `2.0x` text scale and `meetsGuideline(...)`.

---

## Low

### [L1] Duplicate CTA buttons rendered for owners (`'Complementar informações'` and `'Avaliar atendimento'`)
- **File:** [`occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/occurrence_detail_screen.dart#L692-L887)
- **Lines:** `692–705` & `872–884` (`'Avaliar atendimento'`), `750–767` & `864–871` (`'Complementar informações'`)
- **Category:** Focus and keyboard navigation
- **Defect:** When `isOwner` is `true`, `'Complementar informações'` appears twice on the same screen, and `'Avaliar atendimento'` appears twice when `occ.status == OccurrenceStatus.resolved && occ.feedback == null`. This creates redundant focus stops for keyboard and screen reader users.
- **Concrete fix:** Keep the primary CTA block (`692–767`) and only render the bottom feedback status/update button when `occ.feedback != null` (or remove the duplicate `'Complementar informações'` button at `864–871`).

---

### [L2] `_fallbackTile` in `AppAttachmentPreview` lacks `Flexible` around `Text`
- **File:** [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart#L283-L300)
- **Lines:** `283–300`
- **Category:** Text scaling
- **Defect:** Unlike `_seededEvidenceCard` (which wraps `Text` in `Flexible`), `_fallbackTile` places `Text(attachment.label, maxLines: 2, ...)` directly inside `Column(mainAxisSize: MainAxisSize.min)` in a bounded `AspectRatio` container, which can overflow vertically at large text scales in grid thumbnails.
- **Concrete fix:**
```dart
Flexible(
  child: Text(
    attachment.label,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall,
  ),
),
```
