# Accessibility (a11y) Audit Report — `ExecutiveDashboardScreen`

**Target file:** [`executive_dashboard_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart)  
**Related files inspected:**
- [`admin_page_header.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/core/widgets/admin_page_header.dart)
- [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart)
- [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
- [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart)
- [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart)
- [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart)
- [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
- [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
- [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
- [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart)

---

## Summary

| Severity | Count |
| --- | ---: |
| Critical | 0 |
| High | 2 |
| Medium | 5 |
| Low | 3 |

`ExecutiveDashboardScreen` has a strong accessibility foundation: `AppTheme` enforces 48x48dp minimum sizes for Material buttons, `AppBrandTokens` provides WCAG AA/AAA contrast pairs for light and dark themes, `AdminPageHeader` marks the page title with `Semantics(header: true)`, `AppPressable` implements `FocusableActionDetector` with keyboard activation (`Enter`/`Space`) and focus rings, and `widget_test.dart` runs Flutter's accessibility guidelines (`textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`).

However, there are **2 high-severity** defects (horizontal overflow risk under text scaling in KPI/pipeline rows, and undersized `ActionChip` tap targets on Web/Desktop) and **5 medium-severity** defects (missing `MergeSemantics` on KPI cards, contradictory `LinearProgressIndicator` semantics in breakdown cards, missing `Semantics(header: true)` on section headings, omitted priority/status/SLA info in occurrence card semantics, and identical colors for two pipeline stages).

---

## Findings by Severity

### Critical
No critical findings identified.

---

### High

#### 1. Horizontal overflow risk under text scaling in `_KpiCard` and `_PipelineStageButton`
- **Category:** Text Scaling (WCAG 1.4.4 Resize Text / 1.4.10 Reflow)
- **Location:** [`executive_dashboard_screen.dart#L885-L912`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L885-L912) and [`executive_dashboard_screen.dart#L810-L824`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L810-L824)
- **Defect:**
  In `_KpiCard`, the main metric `value` (`fontSize: 30`) and `badgeText` container are placed inside a `Row` separated by `const Spacer()` without `Flexible`/`Expanded` or `Wrap`. In 4-column desktop (`maxWidth >= 1040`) or 2-column tablet (`maxWidth >= 620`) layouts, increasing the system text scale factor (e.g., 1.5x–2.0x) or displaying multi-digit numbers causes a `RenderFlex overflowed` error and clips the badge. Similarly, `_PipelineStageButton` places `count` and `($pct%)` in an unconstrained `Row` inside narrow 4-column cards.
- **Concrete Code Fix:**
  Replace the rigid `Row` + `Spacer()` in `_KpiCard` with `Wrap` (or `Flexible` children), and wrap the `($pct%)` text in `_PipelineStageButton` with `Flexible`:
  ```dart
  // In _KpiCard (lines 885-912):
  Wrap(
    spacing: 8,
    runSpacing: 6,
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.end,
    children: [
      Text(
        value,
        style: Theme.of(context)
            .textTheme
            .displayMedium
            ?.tabular
            .copyWith(fontSize: 30, fontWeight: FontWeight.w800),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isDark ? tokens.surfaceMuted : accent.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          badgeText,
          style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    ],
  )
  ```
  ```dart
  // In _PipelineStageButton (lines 810-824):
  Wrap(
    spacing: 6,
    runSpacing: 2,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        AppFormatters.integer(count),
        style: Theme.of(context).textTheme.titleLarge?.tabular,
      ),
      Text(
        '($pct%)',
        style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
              color: tokens.textSecondary,
            ),
      ),
    ],
  )
  ```

#### 2. `ActionChip` tap targets fall below 44x44px on Web/Desktop
- **Category:** Tap Targets (WCAG 2.5.5 Target Size / 2.5.8 Target Size Minimum)
- **Location:** [`executive_dashboard_screen.dart#L131-L171`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L131-L171)
- **Defect:**
  The three `ActionChip`s in the top summary banner (`para triagem`, `OS aguardando validação`, `SLA vencido`) do not specify `materialTapTargetSize: MaterialTapTargetSize.padded`. Because `03_PAINEL_ADMINISTRATIVO` targets Web/Desktop (`ThemeData.materialTapTargetSize` defaults to `MaterialTapTargetSize.shrinkWrap` on Web, Windows, macOS, and Linux), these chips render at ~33–36px height without a 44x44px or 48x48dp hit target. Additionally, `Wrap(runSpacing: 6)` on mobile can cause adjacent padded hit areas to overlap slightly.
- **Concrete Code Fix:**
  Set `materialTapTargetSize: MaterialTapTargetSize.padded` on each `ActionChip` (or in `AppTheme.chipTheme`) and increase `runSpacing` to `8`:
  ```dart
  Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (needsTriageCount > 0)
        ActionChip(
          materialTapTargetSize: MaterialTapTargetSize.padded,
          label: Text(
            '${AppFormatters.integer(needsTriageCount)} para triagem',
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            context.go('/triage');
          },
        ),
      // Apply materialTapTargetSize: MaterialTapTargetSize.padded to the other ActionChips as well
    ],
  )
  ```

---

### Medium

#### 3. Missing `MergeSemantics` on `_KpiCard`
- **Category:** Semantics and Screen Readers (WCAG 1.3.1 Info and Relationships)
- **Location:** [`executive_dashboard_screen.dart#L853-L922`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L853-L922)
- **Defect:**
  Each `_KpiCard` renders four separate `Text` widgets (`label`, `value`, `badgeText`, `hint`) without `MergeSemantics`. Screen reader users must swipe four times per card (16 swipes across the 4 KPI cards) and hear the numeric `value` (e.g., `"42"`) disconnected from its metric `label`.
- **Concrete Code Fix:**
  Wrap the `AppCard` in `MergeSemantics` and exclude the decorative icon container from semantics:
  ```dart
  return MergeSemantics(
    child: AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
              ),
              const SizedBox(width: 10),
              // ...
            ],
          ),
          // ...
        ],
      ),
    ),
  );
  ```

#### 4. Contradictory `LinearProgressIndicator` semantics and unmerged rows in `_BreakdownCard`
- **Category:** Semantics and Screen Readers (WCAG 1.3.1 / 4.1.2)
- **Location:** [`executive_dashboard_screen.dart#L958-L992`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L958-L992)
- **Defect:**
  Each entry in `_BreakdownCard` renders a `Row` with the category/neighborhood name and count/percentage (`"3 · 2%"`), followed by a `LinearProgressIndicator` with `value: (entry.value / total).clamp(0.06, 1.0)`. Because `LinearProgressIndicator` emits its own semantic node, a screen reader announces the row in 3 fragments and announces `"6%"` (from the clamped `0.06` minimum visual bar) right after `"2%"`.
- **Concrete Code Fix:**
  Wrap the label + count `Row` in `MergeSemantics` and wrap the decorative `LinearProgressIndicator` in `ExcludeSemantics`:
  ```dart
  MergeSemantics(
    child: Builder(
      builder: (context) {
        final pct = ((entry.value / total) * 100).round();
        return Row(
          children: [
            Expanded(
              child: Text(
                entry.key,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${AppFormatters.integer(entry.value)} · $pct%',
              style: Theme.of(context).textTheme.labelMedium?.tabular,
            ),
          ],
        );
      },
    ),
  ),
  const SizedBox(height: 6),
  ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: (entry.value / total).clamp(0.06, 1.0),
        minHeight: 8,
        backgroundColor: tokens.surfaceMuted,
        valueColor: AlwaysStoppedAnimation<Color>(accent),
      ),
    ),
  ),
  ```

#### 5. Section headings lack `Semantics(header: true)`
- **Category:** Semantics and Screen Readers (WCAG 1.3.1 / 2.4.6 Headings and Labels)
- **Location:** [`executive_dashboard_screen.dart#L359-L364`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L359-L364), [`#L389-L392`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L389-L392), [`#L642-L645`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L642-L645), [`#L951`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L951)
- **Defect:**
  While `AdminPageHeader` properly wraps the main page title in `Semantics(header: true)`, the four section titles (`'Metodologia transparente dos indicadores'`, `'Atenção prioritária na fila de triagem'`, `'Fluxo operacional em tempo real'`, and `_BreakdownCard.title`) are plain `Text` widgets. Screen reader users cannot jump between dashboard sections using heading navigation.
- **Concrete Code Fix:**
  Wrap each section heading in `Semantics(header: true, child: ...)`:
  ```dart
  Semantics(
    header: true,
    child: Text(
      'Atenção prioritária na fila de triagem',
      style: Theme.of(context).textTheme.titleLarge,
    ),
  )
  ```

#### 6. Occurrence card `AppPressable.semanticLabel` omits priority, status, and SLA overdue state
- **Category:** Semantics and Screen Readers (WCAG 1.1.1 / 1.3.1)
- **Location:** [`executive_dashboard_screen.dart#L432-L436`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L432-L436)
- **Defect:**
  `AppPressable` sets `excludeChildSemantics: true` by default, hiding the child `PriorityBadge`, `OccurrenceStatusBadge`, `'SLA vencido'` badge, address, and support count from screen readers. The `semanticLabel` (`'Abrir triagem ${occ.protocol}: ${occ.title}'`) omits all of those operational attributes, so screen reader users cannot identify critical or overdue items in the priority queue without opening each one.
- **Concrete Code Fix:**
  Include priority, status, SLA overdue state, and support count in `semanticLabel`:
  ```dart
  AppPressable(
    borderRadius: tokens.cardRadius,
    semanticLabel:
        'Abrir triagem ${occ.protocol}: ${occ.title}. '
        'Prioridade ${occ.priority.label}, status ${occ.status.label}'
        '${occ.isSlaOverdue ? ', SLA vencido' : ''}. '
        '${occ.normalizedAddress}, ${AppFormatters.integer(occ.supportCount)} apoio(s).',
    onTap: () => context.push('/occurrences/${occ.id}'),
    // ...
  )
  ```

#### 7. Identical color used for two different stages in `_OperationalPipelineCard`
- **Category:** Visual and Color Contrast (WCAG 1.4.1 Use of Color / 1.4.11 Non-text Contrast)
- **Location:** [`executive_dashboard_screen.dart#L605-L630`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L605-L630) and [`#L657-L672`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L657-L672)
- **Defect:**
  In `app_brand_tokens.dart`, `AppColors.lightPrimary` and `AppColors.info` are both `Color(0xFF0D47A1)` (and in dark mode `darkPrimary` and `infoDark` are both `Color(0xFF60A5FA)`). Consequently, `'Recebidas e Triagem'` (`primary`) and `'Validação de OS'` (`tokens.info`) render with the exact same color in the stacked progress bar and legend dots, with no gap or border separating segments in the stacked bar.
- **Concrete Code Fix:**
  Use a distinct color for one of the two stages (for example `tokens.primaryInteractive` or a distinct purple/indigo accent) and add a `2px` divider between non-zero segments in the stacked bar:
  ```dart
  // Distinct color for Validação de OS, e.g. tokens.primaryInteractive or Color(0xFF4F46E5) / Color(0xFF818CF8)
  // And in the stacked bar:
  Row(
    children: [
      for (final stage in stages.where((s) => s.count > 0))
        Expanded(
          flex: stage.count,
          child: Container(
            decoration: BoxDecoration(
              color: stage.color,
              border: Border(
                right: BorderSide(color: tokens.surfaceElevated, width: 1.5),
              ),
            ),
          ),
        ),
    ],
  )
  ```

---

### Low

#### 8. `maxLines: 1` truncates occurrence title and address under large text scales
- **Category:** Text Scaling (WCAG 1.4.4 Resize Text)
- **Location:** [`executive_dashboard_screen.dart#L529-L548`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L529-L548)
- **Defect:**
  `occ.title` and `occ.normalizedAddress` both hardcode `maxLines: 1, overflow: TextOverflow.ellipsis`, which clips important context on mobile or at higher text scale factors.
- **Concrete Code Fix:**
  Allow `maxLines: 2` so titles and addresses wrap cleanly before truncating.

#### 9. Focus ring `borderRadius` mismatch on occurrence `AppPressable`
- **Category:** Focus and Keyboard Navigation
- **Location:** [`executive_dashboard_screen.dart#L432-L437`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/dashboard/presentation/executive_dashboard_screen.dart#L432-L437)
- **Defect:**
  `AppPressable` defaults to `borderRadius: 12`, whereas the `AppCard` child uses `tokens.cardRadius` (`18`). When focused via keyboard (`Tab`), the `2.2px` focus ring has sharper corners than the card beneath it.
- **Concrete Code Fix:**
  Pass `borderRadius: tokens.cardRadius` to `AppPressable`.

#### 10. Automated accessibility test coverage gaps in `widget_test.dart`
- **Category:** Automated Accessibility Testing
- **Location:** [`widget_test.dart#L51-L119`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L51-L119)
- **Defect:**
  While `widget_test.dart` runs `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` on Desktop Light, it only runs `textContrastGuideline` on Dark mode and Mobile (`textScale: 1.3`). It does not test tap target/labeled tap target guidelines on Mobile or Dark mode, does not test `textScale: 2.0` (WCAG 200% resize requirement), and does not test `AppErrorView` or `AppEmptyState` on `ExecutiveDashboardScreen`.
- **Concrete Code Fix:**
  Add `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` checks to the Mobile and Dark passes, and add a `textScale: 2.0` pass to catch layout overflows such as Finding #1.
