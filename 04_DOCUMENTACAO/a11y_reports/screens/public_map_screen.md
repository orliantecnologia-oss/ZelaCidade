# Accessibility Audit Report — `PublicMapScreen`

**Target:** `01_APLICATIVO_CIDADAO/lib/features/public_map/presentation/public_map_screen.dart` (`PublicMapScreen`)  
**Audited sub-widgets & theme/test files:**
- `packages/zela_core/lib/src/widgets/zela_map.dart` (`ZelaMapCanvas`, `_MapControlCircleButton`, `_TeardropMarkerPainter`)
- `packages/zela_core/lib/src/widgets/app_status_filter_bar.dart` (`AppStatusFilterBar`, `_SegmentTile`)
- `packages/zela_core/lib/src/widgets/app_pressable.dart` (`AppPressable`)
- `packages/zela_core/lib/src/widgets/app_badges.dart` (`OccurrenceStatusBadge`)
- `packages/zela_core/lib/src/widgets/app_image.dart` (`AppAttachmentPreview`)
- `packages/zela_core/lib/src/widgets/app_state_views.dart` (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
- `packages/zela_core/lib/src/theme/app_brand_tokens.dart` (`AppColors`, `AppBrandTokens`)
- `packages/zela_core/lib/src/theme/app_theme.dart` (`AppTheme`)
- `01_APLICATIVO_CIDADAO/test/widget_test.dart`

---

## Summary of Findings

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 3 |
| Medium | 5 |
| Low | 2 |
| **Total** | **10** |

---

## High Severity Findings

### 1. Color-only status differentiation on map pins (WCAG 1.4.1)
- **File:** `packages/zela_core/lib/src/widgets/zela_map.dart` (lines `353-365`, `506-519`)
- **Defect:** `_TeardropMarkerPainter` draws a checkmark (`✓`) only when `isResolved == true`, while "Em aberto" (`primary`), "Em andamento" (`accentYellow`), and "Encerrada sem execução / Suspensa" (`#475569`) all render the exact same exclamation mark (`!`) glyph. Users with color vision deficiency cannot distinguish open, in-progress, and closed/suspended pins without tapping each pin.
- **Concrete Code Fix:** Pass an enum/status category into `_TeardropMarkerPainter` and draw distinct glyphs per status group (e.g., `!` for open, `⋯` or clock/arrow for in-progress, `✓` for resolved, `×` for closed/suspended):
```dart
// In _TeardropMarkerPainter:
enum _PinGlyph { open, inProgress, resolved, closed }

// In paint():
switch (glyph) {
  case _PinGlyph.resolved:
    final check = ui.Path()
      ..moveTo(cx - 5, cy + 0.5)
      ..lineTo(cx - 1.2, cy + 4.2)
      ..lineTo(cx + 5.5, cy - 3.8);
    canvas.drawPath(check, glyphPaint);
  case _PinGlyph.inProgress:
    for (final dx in [-4.0, 0.0, 4.0]) {
      canvas.drawCircle(Offset(cx + dx, cy), 1.35, Paint()..color = glyphColor);
    }
  case _PinGlyph.closed:
    canvas.drawLine(Offset(cx - 4, cy - 4), Offset(cx + 4, cy + 4), glyphPaint);
    canvas.drawLine(Offset(cx + 4, cy - 4), Offset(cx - 4, cy + 4), glyphPaint);
  case _PinGlyph.open:
    canvas.drawLine(Offset(cx, cy - 5.2), Offset(cx, cy + 0.8), glyphPaint);
    canvas.drawCircle(Offset(cx, cy + 4.8), 1.35, Paint()..color = glyphColor);
}
```

---

### 2. Insufficient non-text contrast on open map pin glyph in Dark Mode & yellow pin against light map (WCAG 1.4.11)
- **File:** `packages/zela_core/lib/src/widgets/zela_map.dart` (lines `353-365`, `491-497`)
- **Defect:**
  1. At line `364`, open occurrence pins set `_ => (primary, Colors.white, false)`. In Dark Mode, `primary` is `AppColors.darkPrimary` (`#60A5FA`), and `Colors.white` on `#60A5FA` has a contrast ratio of **~2.54:1**, failing WCAG 1.4.11 (3:1 minimum for graphical objects).
  2. At line `494`, every pin uses a hardcoded `Colors.white` outer stroke, and the in-progress pin (`tokens.accentYellow` = `#FFC107`) has ~1.5:1 contrast against the light map background (`#F3F6FA`).
- **Concrete Code Fix:** Use `colorScheme.onPrimary` for the glyph on `primary` pins, and use a dark/high-contrast outer stroke (or `tokens.textPrimary` / `tokens.surfaceElevated` depending on brightness) so all pins maintain >= 3:1 contrast against both light and dark map backgrounds:
```dart
// In _buildOccurrenceMarker (zela_map.dart):
final colorScheme = Theme.of(context).colorScheme;
final onPrimary = colorScheme.onPrimary;
// ...
  _ => (primary, onPrimary, false),
```
And pass `outlineColor: Theme.of(context).brightness == Brightness.dark ? tokens.canvas : tokens.textPrimary.withValues(alpha: 0.75)` (or a double stroke) to `_TeardropMarkerPainter` instead of `Colors.white` alone.

---

### 3. Side-by-side filter dropdowns & preview sheet buttons risk truncation/overflow at 2.0x text scale, and `isDense: true` shrinks tap target height (WCAG 1.4.4, 2.5.5)
- **File:** `01_APLICATIVO_CIDADAO/lib/features/public_map/presentation/public_map_screen.dart` (lines `389-455`, `152-211`)
- **Defect:**
  1. In the expandable filters drawer (`lines 389-455`), `Categoria` and `Bairro` `DropdownButtonFormField`s sit side-by-side in a `Row` with `Expanded` and `maxLines: 1, overflow: TextOverflow.ellipsis`. At `textScale = 1.3x–2.0x` on 360–390dp phones, labels like `'Todas as categorias'` and neighborhood names truncate heavily. Additionally, `isDense: true` with `contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)` can reduce the dropdown hit target height below Android's 48dp minimum.
  2. In `_openPreviewSheet` (`lines 152-211`), the `Apoiar ($supportCount)` and `Ver detalhes` buttons sit side-by-side in a `Row` with `Expanded`, causing awkward multi-line wrapping or horizontal crowding at `textScale = 2.0x`.
- **Concrete Code Fix:**
  - Remove `isDense: true` (or add `constraints: BoxConstraints(minHeight: 48)` to `InputDecoration`) and stack the dropdowns vertically when `textScale >= 1.3` or `maxWidth < 480`:
```dart
final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
final stackFilters = scale >= 1.3 || MediaQuery.sizeOf(context).width < 480;
// Render Column when stackFilters is true, Row otherwise; remove isDense: true.
```
  - Similarly, in `_openPreviewSheet`, switch the `Row` of action buttons to a `Column` (with `CrossAxisAlignment.stretch`) when `scale >= 1.3` or `maxWidth < 420`.

---

## Medium Severity Findings

### 4. Filter drawer toggle button omits expanded/collapsed state, and `Badge.count` duplicates semantics (WCAG 4.1.2)
- **File:** `01_APLICATIVO_CIDADAO/lib/features/public_map/presentation/public_map_screen.dart` (lines `248-269`)
- **Defect:** When `_showFiltersDrawer` is `true`, the icon changes to `LucideIcons.x`, but `tooltip` remains `'Filtrar por bairro, categoria ou protocolo'` (or `'Filtros avançados ($activeAdvancedFilters ativo(s))'`). Screen reader users are not informed that the drawer is expanded or that pressing the button closes it. Additionally, `Badge.count` exposes its count text in the semantics tree separately from the `IconButton` tooltip.
- **Concrete Code Fix:**
```dart
Semantics(
  expanded: _showFiltersDrawer,
  child: Badge.count(
    count: activeAdvancedFilters,
    isLabelVisible: activeAdvancedFilters > 0,
    backgroundColor: primary,
    textColor: onPrimary,
    // Exclude badge count from creating a separate semantic node:
    label: ExcludeSemantics(child: Text('$activeAdvancedFilters')),
    child: IconButton(
      tooltip: _showFiltersDrawer
          ? 'Fechar filtros avançados'
          : activeAdvancedFilters > 0
              ? 'Filtros avançados ($activeAdvancedFilters ativo(s))'
              : 'Filtrar por bairro, categoria ou protocolo',
      onPressed: () { ... },
      icon: Icon(_showFiltersDrawer ? LucideIcons.x : LucideIcons.slidersHorizontal, size: 20),
    ),
  ),
)
```

---

### 5. Redundant / conflicting `Semantics` + `Tooltip` labels on map controls and markers (WCAG 4.1.2)
- **File:** `packages/zela_core/lib/src/widgets/zela_map.dart` (lines `307-337`, `383-391`, `415-438`)
- **Defect:**
  - Recenter button (`lines 307-312`): `Semantics(button: true, label: 'Centralizar mapa em Itaperuna')` wraps `Tooltip(message: 'Centralizar mapa')`.
  - Zoom buttons (`lines 415-420`): `Semantics(button: true, label: tooltip)` wraps `Tooltip(message: tooltip)`.
  - Occurrence markers (`lines 383-391`): `Tooltip(message: occ.title)` wraps `AppPressable(semanticLabel: 'Ocorrência ${occ.protocol}: ${occ.title}')`.
  Because `Tooltip` automatically creates a semantic node for its `message`, screen readers announce both labels redundantly.
- **Concrete Code Fix:** Set `excludeFromSemantics: true` on `Tooltip` whenever an inner `Semantics` or `AppPressable` already provides the full accessible label:
```dart
Tooltip(
  message: occ.title,
  excludeFromSemantics: true,
  child: AppPressable(
    borderRadius: 24,
    minSize: 48,
    semanticLabel: 'Ocorrência ${occ.protocol}: ${occ.title}',
    onTap: () => widget.onSelectOccurrence!(occ),
    child: pinVisual,
  ),
)
```
Apply `excludeFromSemantics: true` to the `Tooltip`s at `zela_map.dart:310` and `zela_map.dart:418` as well.

---

### 6. Dynamic filter count lacks `liveRegion` announcement, and modal `SnackBar` renders behind bottom sheet (WCAG 4.1.3)
- **File:** `01_APLICATIVO_CIDADAO/lib/features/public_map/presentation/public_map_screen.dart` (lines `511-523`, `177-187`)
- **Defect:**
  1. When filters change, `'Ocorrências próximas (${AppFormatters.integer(filtered.length)})'` (`lines 511-523`) updates without `liveRegion: true`, so screen reader users are not notified of the updated result count.
  2. In `_openPreviewSheet` (`lines 177-187`), `ScaffoldMessenger.of(context).showSnackBar(...)` displays the support confirmation behind the active modal bottom sheet, where it is visually obscured and outside the modal's semantic focus.
- **Concrete Code Fix:**
  1. Add `liveRegion: true` and `container: true` to the results count header:
```dart
Semantics(
  container: true,
  liveRegion: true,
  header: true,
  child: Text(
    'Ocorrências próximas (${AppFormatters.integer(filtered.length)})',
    ...
  ),
)
```
  2. Display an inline live-region status message inside the modal bottom sheet (`_openPreviewSheet`) when `supported` is toggled, instead of showing a `SnackBar` behind the modal.

---

### 7. Keyboard focus order in `ZelaMapCanvas` places all map markers before zoom/recenter controls, and map controls lack focus indicators (WCAG 2.4.3, 2.4.7)
- **File:** `packages/zela_core/lib/src/widgets/zela_map.dart` (lines `158-339`, `401-439`)
- **Defect:** In `ZelaMapCanvas`'s `Stack`, `FlutterMap` (containing `MarkerLayer` pins) precedes the Zoom (`+`/`-`) and Recenter controls. Keyboard/switch users must tab through every map pin before reaching the zoom or recenter buttons. Furthermore, `_MapControlCircleButton` and the recenter `InkWell` do not render a high-contrast focus ring (unlike `AppPressable` or `AppTheme`'s `IconButton`).
- **Concrete Code Fix:** Wrap `ZelaMapCanvas`'s `Stack` in `FocusTraversalGroup(policy: OrderedTraversalPolicy())`, assign `FocusTraversalOrder(order: NumericFocusOrder(1))` / `(2)` to the Zoom and Recenter controls and `(3)` to `FlutterMap`, and replace the raw `InkWell` in `_MapControlCircleButton` and the recenter button with `AppPressable` (which includes `FocusableActionDetector` and a `2.2px` focus ring).

---

### 8. Automated accessibility tests only cover the initial closed state of `PublicMapScreen`
- **File:** `01_APLICATIVO_CIDADAO/test/widget_test.dart` (lines `44-131`, `171-177`)
- **Defect:** `Visual & A11y Gate: Mapa Público` runs `meetsGuideline(textContrastGuideline)`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` only on the initial state of `PublicMapScreen`. It does not exercise the expanded filters drawer (`_showFiltersDrawer = true`), `AppEmptyState`, or `_openPreviewSheet`, nor does it run `meetsGuideline` checks at `textScale = 1.3` or `2.0`.
- **Concrete Code Fix:** Add dedicated widget tests in `01_APLICATIVO_CIDADAO/test/widget_test.dart` that tap the filter button, enter a non-matching search query to trigger `AppEmptyState`, and tap a map pin to open `_openPreviewSheet`, running all four `meetsGuideline` assertions in both Light and Dark themes.

---

## Low Severity Findings

### 9. `_MapNearbyCard` omits timestamp and support count from `semanticLabel`, and clips subtitle to `maxLines: 1`
- **File:** `01_APLICATIVO_CIDADAO/lib/features/public_map/presentation/public_map_screen.dart` (lines `620-621`, `652-661`)
- **Defect:** `AppPressable` uses `excludeChildSemantics: true` by default, so screen readers only hear `'Ver ocorrência ${occurrence.title}, bairro ${nb.name}, status ${occurrence.status.label}'` and miss `AppFormatters.relativeTime(occurrence.updatedAt)` and `occurrence.supportCount`. Additionally, `maxLines: 1` on line `654` can truncate the relative timestamp at large font scales.
- **Concrete Code Fix:**
```dart
semanticLabel:
    'Ver ocorrência ${occurrence.title}, bairro ${nb.name}, '
    'atualizado ${AppFormatters.relativeTime(occurrence.updatedAt)}, '
    'status ${occurrence.status.label}, '
    '${AppFormatters.integer(occurrence.supportCount)} apoios',
```
And change `maxLines: 1` on line `654` to `maxLines: 2`.

---

### 10. Preview bottom sheet title lacks `Semantics(header: true)` and support button lacks `toggled` trait
- **File:** `01_APLICATIVO_CIDADAO/lib/features/public_map/presentation/public_map_screen.dart` (lines `121-126`, `155-195`)
- **Defect:** `occ.title` in `_openPreviewSheet` is not marked as a semantic header, and the `OutlinedButton.icon` for supporting an occurrence does not expose `Semantics(toggled: supported)`.
- **Concrete Code Fix:**
```dart
Semantics(
  header: true,
  child: Text(
    occ.title,
    style: Theme.of(modalCtx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
  ),
)
```
And wrap the `OutlinedButton.icon` in `Semantics(toggled: supported, child: ...)`.
