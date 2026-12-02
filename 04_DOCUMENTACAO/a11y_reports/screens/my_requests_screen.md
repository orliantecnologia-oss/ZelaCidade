# Accessibility (a11y) Audit Report — `MyRequestsScreen`

- **Target:** [`my_requests_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/my_requests_screen.dart) (`MyRequestsScreen`)
- **Related Sub-Widgets & Theme Files Inspected:**
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart)
  - [`app_status_filter_bar.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_status_filter_bar.dart)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart)
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
  - [`itaperuna_seed.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/data/itaperuna_seed.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart)

---

## Summary by Severity

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 2 |
| Medium | 5 |
| Low | 2 |

### Category Checklist Overview

1. **Semantics and screen readers:** Issues found (incomplete card `semanticLabel`, icon-only `pendingSync` indicator, missing persistent `labelText` on search `TextField`). `AppSkeletonList` and `AppErrorView` properly use `Semantics(container: true, liveRegion: true)`.
2. **Tap targets:** Pass. All interactive elements (`AppBar` `IconButton`, `TextField` clear `IconButton`, `AppStatusFilterBar` tiles with `minSize: 48`, `AppPressable` cards with `minSize: 48`, `FilledButton` with `minimumSize: Size(48, 50)`) meet the 48x48 dp Android / 44x44 pt iOS & WCAG target size guidelines.
3. **Visual and color contrast:** Issues found (`cat.color` icons in Dark Mode fall below 3:1 contrast against `tokens.surfaceElevated` `#131A2A`; `pendingSync` relies on icon/color without text).
4. **Text scaling:** Issues found (unconstrained `Text` in card footer `Row` and unconstrained `OccurrenceStatusBadge` in card header `Row` can overflow at 2.0x text scale; `AppStatusFilterBar` truncates compact labels at 2 lines).
5. **Focus and keyboard navigation:** Mostly good (`AppPressable` uses `FocusableActionDetector` with Enter/Space activation and visible 2.2px focus borders; `AppTheme` defines focus borders on buttons). Minor enhancement suggested for `TextInputAction.search`.
6. **Automated accessibility testing:** Issue found (`MyRequestsScreen` is missing from `widget_test.dart`'s `meetsGuideline` and text-scale test suite).

---

## Critical Findings

_None._

---

## High Findings

### [H-1] Unconstrained `Text` in card footer `Row` causes `RenderFlex` overflow at large text scales
- **Category:** Text scaling
- **Location:** [`my_requests_screen.dart:254-272`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/my_requests_screen.dart#L254-L272)
- **Defect:** Inside the occurrence card's bottom `Row`, `Text('Atualizada em ${AppFormatters.dateTime(occ.updatedAt)}', ...)` is placed directly as a non-flexible child alongside the optional `wifiOff` icon. When the user increases the system text scale factor (e.g., 2.0x) or uses a narrow viewport, the text exceeds the available card width and triggers a `RenderFlex overflowed` error or clips.
- **Concrete Code Fix:**
```dart
Row(
  children: [
    Expanded(
      child: Text(
        'Atualizada em ${AppFormatters.dateTime(occ.updatedAt)}',
        style: Theme.of(context).textTheme.bodySmall?.tabular,
      ),
    ),
    if (occ.pendingSync) ...[
      const SizedBox(width: 8),
      Tooltip(
        message: 'Aguardando sincronização',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.wifiOff,
              size: 13,
              color: context.tokens.warning,
              semanticLabel: 'Aguardando sincronização',
            ),
          ],
        ),
      ),
    ],
  ],
),
```

### [H-2] Missing automated accessibility (`meetsGuideline`) tests for `MyRequestsScreen`
- **Category:** Automated accessibility testing
- **Location:** [`widget_test.dart:133-186`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L133-L186)
- **Defect:** The visual & accessibility gate in `widget_test.dart` validates `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, Dark Mode, and `textScale` 1.3x / 2.0x for six other citizen screens, but `MyRequestsScreen` is not tested at all. Regressions in contrast, tap targets, semantic labels, or font-scale overflow on `MyRequestsScreen` will go undetected by CI.
- **Concrete Code Fix:** Add a test case in `01_APLICATIVO_CIDADAO/test/widget_test.dart` importing `MyRequestsScreen` and running `_verifyScreen` (ideally covering both the unauthenticated empty state and an authenticated populated state with `ProviderScope` overrides):
```dart
import 'package:zela_cidadao/features/occurrences/presentation/my_requests_screen.dart';

// Inside main():
testWidgets('Visual & A11y Gate: Minhas Solicitações', (tester) async {
  await _verifyScreen(
    tester: tester,
    name: 'citizen_my_requests',
    captureGoldens: false,
    builder: () => const MyRequestsScreen(),
  );
});
```

---

## Medium Findings

### [M-1] Incomplete `semanticLabel` on `AppPressable` card omits category, neighborhood, date, and sync status
- **Category:** Semantics and screen readers
- **Location:** [`my_requests_screen.dart:205-210`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/my_requests_screen.dart#L205-L210) (and [`app_pressable.dart:17,71-73`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L17))
- **Defect:** `AppPressable` defaults to `excludeChildSemantics: true`, which wraps the entire `AppCard` in `ExcludeSemantics`. As a result, screen readers only announce `semanticLabel`, which currently reads `'Protocolo ${occ.protocol}: ${occ.title}. Status ${occ.status.label}'`. Category, neighborhood, last-updated timestamp, and `pendingSync` state are completely hidden from screen reader users.
- **Concrete Code Fix:** Include all card information in `AppPressable.semanticLabel`:
```dart
final syncNote = occ.pendingSync ? ' Aguardando sincronização.' : '';
return AppPressable(
  key: ValueKey(occ.id),
  semanticLabel:
      'Protocolo ${occ.protocol}: ${occ.title}. '
      '${cat.name}, bairro ${nb.name}. '
      'Status ${occ.status.label}. '
      'Atualizada em ${AppFormatters.dateTime(occ.updatedAt)}.$syncNote',
  onTap: () => context.push('/occurrences/${occ.id}'),
  child: AppCard(
    // ...
  ),
);
```

### [M-2] Category icon colors (`cat.color`) fail WCAG 3:1 non-text contrast in Dark Mode
- **Category:** Visual and color contrast
- **Location:** [`my_requests_screen.dart:218-222`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/my_requests_screen.dart#L218-L222) and [`itaperuna_seed.dart:254,576,616`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/data/itaperuna_seed.dart#L254)
- **Defect:** `Icon(cat.iconData, size: 16, color: cat.color)` renders light-theme category colors directly on `tokens.surfaceElevated` (`#131A2A` in Dark Mode). Several category colors fail the WCAG 2.1 AA 3:1 non-text contrast ratio against `#131A2A`:
  - `0xFF1D4ED8` (Vias e pavimentação): ~2.59:1
  - `0xFF4338CA` (Sinalização): ~2.20:1
  - `0xFF475569` (Outros): ~2.29:1
- **Concrete Code Fix:** Compute a dark-mode-safe luminance-adjusted color (or use a tonal icon badge / `Theme.of(context).brightness == Brightness.dark` helper) when rendering `cat.color` on dark surfaces:
```dart
Color _accessibleCategoryColor(BuildContext context, Color base) {
  if (Theme.of(context).brightness != Brightness.dark) return base;
  final hsl = HSLColor.fromColor(base);
  return hsl.withLightness(hsl.lightness.clamp(0.65, 0.80)).toColor();
}

// Usage in MyRequestsScreen:
Icon(
  cat.iconData,
  size: 16,
  color: _accessibleCategoryColor(context, cat.color),
),
```

### [M-3] Pending sync indicator relies solely on an unlabeled icon (`LucideIcons.wifiOff`)
- **Category:** Semantics and screen readers / Visual and color contrast
- **Location:** [`my_requests_screen.dart:263-270`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/my_requests_screen.dart#L263-L270)
- **Defect:** When `occ.pendingSync` is `true`, only a 13px `LucideIcons.wifiOff` icon is rendered with no accompanying text, `Tooltip`, or `semanticLabel`. Users who rely on screen readers or who do not recognize the small icon cannot tell what it means.
- **Concrete Code Fix:** Add a `Tooltip` + `semanticLabel` (or a compact text label `'Pendente de envio'`) and include it in the card's `semanticLabel` (see `[H-1]` and `[M-1]`).

### [M-4] `OccurrenceStatusBadge` in card header `Row` is not wrapped in `Flexible`
- **Category:** Text scaling
- **Location:** [`my_requests_screen.dart:216-238`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/my_requests_screen.dart#L216-L238)
- **Defect:** In the card header `Row`, `occ.protocol` is wrapped in `Expanded`, while `OccurrenceStatusBadge` is a non-flexible child. In Flutter, non-flexible `Row` children are laid out with unbounded width before `Expanded` receives the remaining space. Even though `_TonalBadge` uses `Flexible` internally, it receives infinite maxWidth from the outer `Row`, so at large text scales (e.g., 2.0x) with long status labels (e.g., `'Aguardando informação'`), the badge can push `Expanded` to 0 width and overflow the `Row`.
- **Concrete Code Fix:** Wrap `OccurrenceStatusBadge` in `Flexible` (or use `Wrap` with `crossAxisAlignment: WrapCrossAlignment.center`) so the badge can wrap its label cleanly within the card width:
```dart
Row(
  children: [
    Icon(
      cat.iconData,
      size: 16,
      color: _accessibleCategoryColor(context, cat.color),
    ),
    const SizedBox(width: 6),
    Expanded(
      child: Text(
        occ.protocol,
        style: Theme.of(context).textTheme.labelMedium?.tabular,
      ),
    ),
    const SizedBox(width: 8),
    Flexible(
      child: OccurrenceStatusBadge(
        status: occ.status,
        compact: true,
      ),
    ),
  ],
),
```

### [M-5] Search `TextField` lacks a persistent `labelText`
- **Category:** Semantics and screen readers
- **Location:** [`my_requests_screen.dart:96-113`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/my_requests_screen.dart#L96-L113)
- **Defect:** The search `TextField` only sets `hintText: 'Buscar por protocolo ou título...'` without `labelText`. Once the user types a query, `hintText` disappears visually and screen readers lose the field's label context. Additionally, the search also matches `o.normalizedAddress` (line 148), which is not mentioned in the hint.
- **Concrete Code Fix:**
```dart
TextField(
  controller: _searchCtrl,
  textInputAction: TextInputAction.search,
  onChanged: (_) => setState(() {}),
  decoration: InputDecoration(
    labelText: 'Buscar solicitações',
    hintText: 'Protocolo, título ou endereço...',
    prefixIcon: const Icon(LucideIcons.search, size: 18),
    suffixIcon: _searchCtrl.text.isNotEmpty
        ? IconButton(
            tooltip: 'Limpar busca',
            icon: const Icon(LucideIcons.x, size: 16),
            onPressed: () {
              _searchCtrl.clear();
              setState(() {});
            },
          )
        : null,
  ),
),
```

---

## Low Findings

### [L-1] Filter segment labels in `AppStatusFilterBar` compact grid cap at `maxLines: 2` with ellipsis
- **Category:** Text scaling
- **Location:** [`app_status_filter_bar.dart:244-248`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_status_filter_bar.dart#L244-L248)
- **Defect:** In compact grid mode (`singleLine == false`), `Text(segment.label, maxLines: 2, overflow: TextOverflow.ellipsis)` can truncate longer filter labels when `textScale` is 2.0x.
- **Concrete Code Fix:** Allow unlimited lines in compact mode:
```dart
Text(
  segment.label,
  maxLines: singleLine ? 1 : null,
  overflow: singleLine ? TextOverflow.ellipsis : TextOverflow.visible,
  style: theme.textTheme.labelMedium?.copyWith(
    color: labelColor,
    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    height: 1.15,
  ),
),
```

### [L-2] Search `TextField` lacks `textInputAction: TextInputAction.search` and live result count feedback
- **Category:** Focus and keyboard navigation / Semantics and screen readers
- **Location:** [`my_requests_screen.dart:96-113, 151-175`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/occurrences/presentation/my_requests_screen.dart#L96-L113)
- **Defect:** Software keyboards show a generic action button instead of a Search action, and screen reader users do not receive a live-region announcement when filtering/searching yields 0 results.
- **Concrete Code Fix:** Set `textInputAction: TextInputAction.search` on `TextField` (included in `[M-5]`), and wrap the empty-filter `AppEmptyState` in `Semantics(container: true, liveRegion: true, child: ...)` so screen readers announce when no requests match the current filter/query.
