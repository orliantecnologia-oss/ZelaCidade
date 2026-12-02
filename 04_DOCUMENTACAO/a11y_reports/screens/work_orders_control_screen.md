# Accessibility (a11y) Audit Report — `WorkOrdersControlScreen`

**Target:** `03_PAINEL_ADMINISTRATIVO/lib/features/work_orders/presentation/work_orders_control_screen.dart` (`WorkOrdersControlScreen`)  
**Directly Inspected Sub-widgets & Files:**
- `03_PAINEL_ADMINISTRATIVO/lib/core/widgets/admin_page_header.dart` (`AdminPageHeader`)
- `packages/zela_core/lib/src/widgets/app_status_filter_bar.dart` (`AppStatusFilterBar`, `AppFilterSegment`, `_SegmentTile`)
- `packages/zela_core/lib/src/widgets/app_badges.dart` (`WorkOrderStatusBadge`, `PriorityBadge`)
- `packages/zela_core/lib/src/widgets/app_card.dart` (`AppCard`)
- `packages/zela_core/lib/src/widgets/app_pressable.dart` (`AppPressable`)
- `packages/zela_core/lib/src/widgets/app_state_views.dart` (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
- `packages/zela_core/lib/src/theme/app_brand_tokens.dart` (`AppColors`, `AppBrandTokens`)
- `packages/zela_core/lib/src/theme/app_theme.dart` (`AppTheme`)
- `03_PAINEL_ADMINISTRATIVO/test/widget_test.dart`

---

## Summary

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 2 |
| Medium | 3 |
| Low | 2 |

Overall, `WorkOrdersControlScreen` has strong foundational accessibility: it sets a page `Title`, uses `AdminPageHeader` with `Semantics(header: true)`, uses multi-signal badges (`WorkOrderStatusBadge`, `PriorityBadge`), meets 48x48dp tap target minimums across buttons and filter segments, and passes WCAG AA contrast ratios in both light and dark themes. The main gaps are an inaccurate hardcoded semantic noun in `AppStatusFilterBar`, focus loss when opening/closing dialogs, text truncation risks at 200% text scaling, and missing automated a11y test coverage for dialogs and mobile/2.0x layouts.

---

## Findings

### High

#### 1. Inaccurate screen reader announcement in `AppStatusFilterBar`
- **Category:** 1. Semantics and screen readers
- **Location:** `packages/zela_core/lib/src/widgets/app_status_filter_bar.dart:180-182` (rendered at `work_orders_control_screen.dart:309`)
- **Defect:** `_SegmentTile` hardcodes `'ocorrência(s)'` in `semanticWithCount`:
  ```dart
  final semanticWithCount = segment.count == null
      ? semanticText
      : '$semanticText, ${segment.count} ocorrência(s)';
  ```
  On `WorkOrdersControlScreen`, this filter bar filters **ordens de serviço (OS)**, not occurrences, causing screen readers to announce misleading information (e.g., `"Em execução, filtro ativo, 3 ocorrência(s)"`).
- **Fix:** Add an optional `countSemanticsLabel` (or `itemNoun`) parameter to `AppStatusFilterBar` and pass `'ordem(ns) de serviço'` from `WorkOrdersControlScreen`:
  ```dart
  // In AppStatusFilterBar:
  const AppStatusFilterBar({
    super.key,
    required this.segments,
    required this.selectedValue,
    required this.onSelected,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 8),
    this.itemNoun = 'ocorrência(s)',
  });
  final String itemNoun;

  // In _SegmentTile:
  final semanticWithCount = segment.count == null
      ? semanticText
      : '$semanticText, ${segment.count} $itemNoun';
  ```
  ```dart
  // In WorkOrdersControlScreen (line 309):
  AppStatusFilterBar<_WoFilter>(
    padding: EdgeInsets.zero,
    selectedValue: _filter,
    itemNoun: 'ordem(ns) de serviço',
    onSelected: (val) => setState(() => _filter = val),
    ...
  )
  ```

#### 2. Keyboard focus is lost when opening and closing modal dialogs
- **Category:** 5. Focus and keyboard navigation
- **Location:** `03_PAINEL_ADMINISTRATIVO/lib/features/work_orders/presentation/work_orders_control_screen.dart:33` (`_openReturnDialog`) and `99` (`_openCreateDialog`)
- **Defect:** Both `_openReturnDialog` and `_openCreateDialog` call `FocusManager.instance.primaryFocus?.unfocus();` before `showDialog(...)` and never restore focus to the invoking button when the dialog closes. Keyboard and switch-control users lose their navigation position and must Tab from the top of the page after dismissing a dialog.
- **Fix:** Capture the previously focused node before opening the dialog and restore it after `showDialog` completes:
  ```dart
  Future<void> _openReturnDialog(WorkOrder wo) async {
    final previousFocus = FocusManager.instance.primaryFocus;
    ...
    final ok = await showDialog<bool>(...);
    if (previousFocus != null && previousFocus.canRequestFocus) {
      previousFocus.requestFocus();
    }
    ...
  }
  ```
  Apply the same pattern to `_openCreateDialog` (line 99).

---

### Medium

#### 3. Text truncation at large text scales in `AppStatusFilterBar` and `_openCreateDialog` dropdowns
- **Category:** 4. Text scaling
- **Location:**
  - `packages/zela_core/lib/src/widgets/app_status_filter_bar.dart:244-253`
  - `03_PAINEL_ADMINISTRATIVO/lib/features/work_orders/presentation/work_orders_control_screen.dart:139-143`, `168-172`, `189-193`
- **Defect:**
  - `_SegmentTile` in `AppStatusFilterBar` sets `maxLines: singleLine ? 1 : 2` with `overflow: TextOverflow.ellipsis`, which can truncate longer labels such as `"Aguardando validação"` when the system text scale factor is increased (e.g., 1.5x–2.0x).
  - `DropdownMenuItem` children inside `_openCreateDialog` set `maxLines: 1, overflow: TextOverflow.ellipsis`, clipping occurrence protocols, titles, and department names when text is scaled up or on narrow viewports.
- **Fix:** Allow text wrapping without ellipsis truncation in compact mode and in open dropdown menu items:
  ```dart
  // In _SegmentTile (app_status_filter_bar.dart:244):
  Expanded(
    child: Text(
      segment.label,
      maxLines: singleLine ? 1 : null,
      overflow: singleLine ? TextOverflow.ellipsis : TextOverflow.visible,
      style: theme.textTheme.labelMedium?.copyWith(
        color: labelColor,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        height: 1.15,
      ),
    ),
  )
  ```
  ```dart
  // In _openCreateDialog DropdownButtonFormField (work_orders_control_screen.dart:139):
  DropdownMenuItem(
    value: o.id,
    child: Text('${o.protocol} • ${o.title}'),
  )
  ```

#### 4. Implicit `foregroundColor` coupling on success `FilledButton.icon`
- **Category:** 3. Visual and color contrast
- **Location:** `03_PAINEL_ADMINISTRATIVO/lib/features/work_orders/presentation/work_orders_control_screen.dart:521-524`
- **Defect:** The `"Validar e concluir ao cidadão"` button overrides `backgroundColor: tokens.success` via `FilledButton.styleFrom` without specifying `foregroundColor`. It currently inherits `onPrimary` from `AppTheme.filledButtonTheme` (`#FFFFFF` on `#047857` = 5.48:1 in light mode; `#0B0F17` on `#34D399` = 9.74:1 in dark mode), which passes today only by coincidence of `onPrimary` matching `tokens.success` luminance in both themes.
- **Fix:** Explicitly bind `foregroundColor` to `colorScheme.onSecondary` (which pairs with `tokens.success` in `AppTheme`):
  ```dart
  FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: tokens.success,
      foregroundColor: Theme.of(context).colorScheme.onSecondary,
    ),
    ...
  )
  ```

#### 5. Automated accessibility tests skip mobile tap-target guidelines, dialogs, and 2.0x text scaling
- **Category:** 6. Automated accessibility testing
- **Location:** `03_PAINEL_ADMINISTRATIVO/test/widget_test.dart:51-119`
- **Defect:** `widget_test.dart` runs `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` only on Desktop Light (`1280x820`, `textScale: 1.0`). On Mobile Light (`390x844`, `textScale: 1.3`), where `AdminPageHeader` and `AppStatusFilterBar` switch to compact layouts, only `textContrastGuideline` is checked. Additionally, `_openCreateDialog`, `_openReturnDialog`, `AppEmptyState`, and `textScale: 2.0` are not tested against `meetsGuideline`.
- **Fix:** Add a dedicated accessibility widget test for `WorkOrdersControlScreen` covering mobile tap targets, 2.0x text scaling, and dialog states:
  ```dart
  testWidgets('WorkOrdersControlScreen a11y guidelines (mobile, 2.0x, dialogs)',
      (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _buildAdminHarness(
          screen: const WorkOrdersControlScreen(),
          theme: AppTheme.light,
          size: const Size(390, 844),
          textScale: 2.0,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(find.text('Emitir nova OS'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      await tester.binding.setSurfaceSize(null);
      handle.dispose();
    }
  });
  ```

---

### Low

#### 6. Filtered result count does not use a semantic live region
- **Category:** 1. Semantics and screen readers
- **Location:** `03_PAINEL_ADMINISTRATIVO/lib/features/work_orders/presentation/work_orders_control_screen.dart:428-431`
- **Defect:** When the user switches status filters in `AppStatusFilterBar`, the result count `Text` (`'${AppFormatters.integer(filtered.length)} ordem(ns) de serviço'`) updates visually without notifying screen readers.
- **Fix:** Wrap the count `Text` in `Semantics(container: true, liveRegion: true, ...)`:
  ```dart
  Semantics(
    container: true,
    liveRegion: true,
    child: Text(
      '${AppFormatters.integer(filtered.length)} ordem(ns) de serviço',
      style: Theme.of(context).textTheme.titleSmall?.tabular,
    ),
  )
  ```

#### 7. `_openCreateDialog` does not use `AlertDialog(scrollable: true)`
- **Category:** 4. Text scaling
- **Location:** `03_PAINEL_ADMINISTRATIVO/lib/features/work_orders/presentation/work_orders_control_screen.dart:125-127`
- **Defect:** Unlike `_openReturnDialog` (line 42), `_openCreateDialog` wraps only `content` in `SingleChildScrollView` instead of setting `scrollable: true` on `AlertDialog`. At 2.0x+ text scaling on compact screens, non-scrollable `title` and `actions` reduce the available space for `content`.
- **Fix:** Use `AlertDialog(scrollable: true, ...)` consistently:
  ```dart
  AlertDialog(
    scrollable: true,
    title: const Text('Nova Ordem de Serviço'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [ ... ],
    ),
    actions: [ ... ],
  )
  ```
