# Accessibility (a11y) Audit Report — `OccurrencesTriageScreen`

**Target:** [`occurrences_triage_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/occurrences_triage_screen.dart)  
**Sub-widgets & Theme Inspected:**
- [`admin_page_header.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/core/widgets/admin_page_header.dart)
- [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart)
- [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart)
- [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
- [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart)
- [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart)
- [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
- [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
- [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart)

---

## Summary by Severity

| Severity | Count |
| --- | ---: |
| Critical | 0 |
| High | 1 |
| Medium | 2 |
| Low | 2 |

---

## Findings

### High

#### 1. Occurrence cards exclude all child semantics, hiding critical triage metadata from screen readers
- **Category:** Semantics and screen readers (WCAG 1.3.1 Info and Relationships, 4.1.2 Name, Role, Value)
- **Location:** [`occurrences_triage_screen.dart#L438-L582`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/occurrences_triage_screen.dart#L438-L582) (via [`app_pressable.dart#L17`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L17))
- **Defect:** `AppPressable` defaults to `excludeChildSemantics: true` (`ExcludeSemantics(child: widget.child)`). Because `OccurrencesTriageScreen` does not override this or include the card's metadata in `semanticLabel`, screen readers only announce `'Inspecionar ${occ.protocol}: ${occ.title}'`. All triage-critical information inside the card—status (`OccurrenceStatusBadge`), priority (`PriorityBadge`), `'Sugestão IA pendente'`, `'SLA vencido'`, category, neighborhood, address, citizen name, department, support count, and creation date—is completely invisible to assistive technologies.
- **Concrete Fix:** Build a structured, concise `semanticLabel` on `AppPressable` that includes the key triage attributes so the entire card remains a single clean button announcement without redundant child reading:

```dart
final slaLabel = occ.isSlaOverdue ? ', SLA vencido' : '';
final aiLabel = occ.aiSuggestion?.humanDecision == 'pending'
    ? ', Sugestão IA pendente'
    : '';

return AppPressable(
  key: ValueKey(occ.id),
  semanticLabel:
      'Inspecionar ${occ.protocol}: ${occ.title}. '
      'Status: ${occ.status.label}. '
      'Prioridade: ${occ.priority.label}'
      '$aiLabel$slaLabel. '
      '${cat.name}, ${nb.name}, ${occ.normalizedAddress}. '
      'Setor: ${dept?.acronym ?? 'Triagem inicial'}. '
      'Solicitante: ${occ.citizenName}, ${occ.supportCount} apoios.',
  onTap: () {
    HapticFeedback.lightImpact();
    context.push('/occurrences/${occ.id}');
  },
  child: AppCard(
    // ...
  ),
);
```

---

### Medium

#### 2. Filter dropdowns truncate labels (`maxLines: 1`) in 2-column mobile layout under text scaling
- **Category:** Text scaling (WCAG 1.4.4 Resize Text)
- **Location:** [`occurrences_triage_screen.dart#L210-L335`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/occurrences_triage_screen.dart#L210-L335)
- **Defect:** Each `DropdownButtonFormField` uses `maxLines: 1` and `overflow: TextOverflow.ellipsis` on every `DropdownMenuItem` (`Status`, `Prioridade`, `Categoria`, `Bairro`). When `constraints.maxWidth < 900`, the layout renders two dropdowns side by side in a `Row` (`cols == 2`). On mobile widths (e.g., `390px`) with increased system text scaling (`1.3x`–`2.0x`), labels such as `'Todas as prioridades'`, `'Todas as categorias'`, and `'Aguardando informação'` are clipped with ellipsis.
- **Concrete Fix:** Stack the filter dropdowns into 1 column on narrow viewports or high text scales (e.g., `constraints.maxWidth < 520 || MediaQuery.textScalerOf(context).scale(1) >= 1.3`) and allow up to 2 lines in menu items:

```dart
LayoutBuilder(
  builder: (context, constraints) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cols = constraints.maxWidth >= 900
        ? 4
        : (constraints.maxWidth >= 560 && textScale < 1.3 ? 2 : 1);
    // ...
    // In DropdownMenuItem Text widgets:
    // maxLines: 2,
    // overflow: TextOverflow.ellipsis,
    // ...
    if (cols == 1) {
      return Column(
        children: [
          for (var i = 0; i < filters.length; i++) ...[
            filters[i],
            if (i < filters.length - 1) const SizedBox(height: 10),
          ],
        ],
      );
    }
    // existing cols == 4 and cols == 2 branches
  },
)
```

#### 3. Automated accessibility tests skip tap-target/label guidelines on Mobile 1.3x and omit empty/error states
- **Category:** Automated accessibility testing
- **Location:** [`widget_test.dart#L84-L114`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L84-L114)
- **Defect:** While `OccurrencesTriageScreen` (`admin_triage`) is included in `widget_test.dart`, the Mobile `1.3x` text-scale pass (lines 101–113) and Dark theme pass (lines 93–99) only assert `textContrastGuideline`, omitting `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline`. Additionally, no test exercises the empty-filter state (`AppEmptyState`), error state (`AppErrorView`), or semantic announcements of occurrence cards.
- **Concrete Fix:** Assert all four Flutter accessibility guidelines on Mobile `1.3x` as well, and add a focused widget test for `OccurrencesTriageScreen` covering empty state and card semantics:

```dart
// In widget_test.dart Mobile 1.3x block:
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
```

---

### Low

#### 4. Dynamic filter result count lacks `liveRegion: true` announcement
- **Category:** Semantics and screen readers (WCAG 4.1.3 Status Messages)
- **Location:** [`occurrences_triage_screen.dart#L414-L417`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/occurrences_triage_screen.dart#L414-L417)
- **Defect:** When the user types in the search box or toggles queue pills/dropdowns/checkboxes, the result count text (`'${AppFormatters.integer(filtered.length)} ocorrência(s) encontrada(s)'`) updates dynamically without a semantic live region, so screen reader users are not informed of the updated count.
- **Concrete Fix:** Wrap the result count `Text` in a `Semantics` live region:

```dart
Semantics(
  container: true,
  liveRegion: true,
  child: Text(
    '${AppFormatters.integer(filtered.length)} ocorrência(s) encontrada(s)',
    style: Theme.of(context).textTheme.titleSmall?.tabular,
  ),
),
```

#### 5. `_TriageQueuePill` label `Text` lacks `Flexible`, risking horizontal overflow at extreme text scales
- **Category:** Text scaling (WCAG 1.4.4 Resize Text)
- **Location:** [`occurrences_triage_screen.dart#L658-L666`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/occurrences_triage_screen.dart#L658-L666)
- **Defect:** Inside `_TriageQueuePill`, `Row(mainAxisSize: MainAxisSize.min, ...)` renders `Text(label)` without `Flexible`. At very large system font scales (`2.0x`–`3.0x`) on narrow screens, a pill whose text exceeds the viewport width can cause a `RenderFlex` overflow.
- **Concrete Fix:** Wrap `Text(label)` in `Flexible`:

```dart
Flexible(
  child: Text(
    label,
    style: theme.textTheme.labelMedium?.copyWith(
      color: selected
          ? (isDark ? tokens.textPrimary : primary)
          : tokens.textPrimary,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    ),
  ),
),
```

---

## Passing Checks
- **Page Header:** `AdminPageHeader` marks the screen title with `Semantics(header: true)`.
- **Tap Targets:** `OutlinedButton.icon` (`48x48` min), `_TriageQueuePill` (`minSize: 48`), `IconButton` (`Limpar busca`), `DropdownButtonFormField`, `CheckboxListTile`, and occurrence `AppPressable` cards all meet `>= 48x48dp`.
- **Visual & Color Contrast:** `AppBrandTokens.light()` and `AppBrandTokens.dark()` maintain WCAG AA/AAA contrast across text, tonal badges (`OccurrenceStatusBadge`, `PriorityBadge`, `'SLA vencido'`), and surfaces; queue pills and badges pair color with explicit text/icons rather than relying on color alone.
- **Focus & Keyboard Navigation:** `AppPressable` uses `FocusableActionDetector` with `Enter`/`Space` activation and a `2.2px` focus border; `ListView` maintains logical top-to-bottom focus traversal without overlaid floating buttons.
- **Text Scaling Respect:** No `textScaleFactor` or `TextScaler` overrides exist in `OccurrencesTriageScreen`.
