# Accessibility Audit Report: `AdminOperationalMapScreen`

- **Target Screen**: [`admin_operational_map_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart) (`AdminOperationalMapScreen`)
- **Direct Sub-Widgets & Theme Inspected**:
  - [`admin_page_header.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/core/widgets/admin_page_header.dart) (`AdminPageHeader`)
  - [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart) (`ZelaMapCanvas`)
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart) (`OccurrenceStatusBadge`, `PriorityBadge`)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart) (`AppAttachmentPreview`)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) & [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
- **Automated Test File Inspected**: [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart)

---

## Summary of Findings

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 3 |
| Medium | 4 |
| Low | 2 |

---

## High Severity

### 1. Insufficient Contrast on Default Map Pins in Dark Mode
- **File**: [`zela_map.dart#L353-L365`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L353-L365)
- **Category**: Visual and Color Contrast (WCAG 2.1 SC 1.4.11 Non-text Contrast)
- **Defect**: In `_buildOccurrenceMarker`, default status markers (`Recebida / Triagem`, etc.) use `(primary, Colors.white, false)`. In dark mode, `primary` is `AppColors.darkPrimary` (`#60A5FA`), which yields a contrast ratio of **~2.54:1** against `Colors.white` for the `!` glyph inside the pin—failing the 3:1 minimum contrast requirement. (`selectedPin` at line 222 correctly uses `onPrimary`, whereas `_buildOccurrenceMarker` hardcodes `Colors.white`.)
- **Code Fix**:
```dart
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final (Color pinBg, Color glyphColor, bool isResolved) = switch (occ.status) {
      OccurrenceStatus.resolved => (const Color(0xFF16A34A), Colors.white, true),
      OccurrenceStatus.forwarded ||
      OccurrenceStatus.scheduled ||
      OccurrenceStatus.inExecution ||
      OccurrenceStatus.awaitingInfo ||
      OccurrenceStatus.reopened =>
        (tokens.accentYellow, AppColors.onAccentYellow, false),
      OccurrenceStatus.closedWithoutExecution ||
      OccurrenceStatus.suspended =>
        (const Color(0xFF475569), Colors.white, false),
      _ => (primary, onPrimary, false),
    };
```

### 2. Occluded Focus Indicator on Map Recenter Button
- **File**: [`zela_map.dart#L307-L337`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L307-L337)
- **Category**: Focus and Keyboard Navigation (WCAG 2.1 SC 2.4.7 Focus Visible)
- **Defect**: The recenter button uses `InkWell` + `Ink` without a local `Material` ancestor inside the `Positioned` layer. `Ink` and `InkWell` paint their decoration, hover, splash, and keyboard focus highlight onto the nearest ancestor `Material` (`Scaffold`), which sits behind `ZelaMapCanvas`'s opaque `Container` and `CustomPaint` (`_CartographicGridPainter`). As a result, keyboard focus highlights on the recenter button are completely hidden.
- **Code Fix**: Wrap the `InkWell` in a local `Material` widget (matching `_MapControlCircleButton`):
```dart
            if (widget.onRecenter != null)
              Positioned(
                right: 12,
                bottom: 12,
                child: Tooltip(
                  message: 'Centralizar mapa em Itaperuna',
                  excludeFromSemantics: true,
                  child: Semantics(
                    button: true,
                    label: 'Centralizar mapa em Itaperuna',
                    child: Material(
                      color: tokens.surfaceElevated,
                      shape: const CircleBorder(),
                      elevation: 4,
                      shadowColor: Colors.black.withValues(alpha: 0.14),
                      child: InkWell(
                        onTap: _handleRecenter,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(
                            LucideIcons.navigation,
                            size: 20,
                            color: primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
```

### 3. Focus Loss and Missing Live-Region Announcement on Occurrence Selection/Deselection
- **File**: [`admin_operational_map_screen.dart#L129-L132`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart#L129-L132), [`#L227-L231`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart#L227-L231), [`#L312-L315`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart#L312-L315)
- **Category**: Semantics and Screen Readers / Focus and Keyboard Navigation (WCAG 2.1 SC 2.4.3 Focus Order, SC 4.1.3 Status Messages)
- **Defect**:
  1. Selecting an occurrence from `"Destaques neste recorte"` unmounts the list and replaces it with the selected occurrence detail card, causing keyboard focus to be lost. Activating `"Fechar seleção"` similarly unmounts the button and drops focus.
  2. When a user selects a pin on the map or clears the selection, there is no `Semantics(liveRegion: true)` announcement informing screen reader users that the inspector pane has updated.
- **Code Fix**: Add `FocusNode` management for transitioning between the list and detail inspector, and include a live-region announcement:
```dart
  final FocusNode _closeSelectionFocusNode = FocusNode();
  final FocusNode _inspectorTitleFocusNode = FocusNode();

  @override
  void dispose() {
    _closeSelectionFocusNode.dispose();
    _inspectorTitleFocusNode.dispose();
    super.dispose();
  }

  void _selectOccurrence(Occurrence occ) {
    setState(() => _selected = occ);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _closeSelectionFocusNode.requestFocus();
    });
  }

  void _clearSelection() {
    setState(() => _selected = null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _inspectorTitleFocusNode.requestFocus();
    });
  }
```
And render a live region inside `_buildInspectorPane`:
```dart
Semantics(
  container: true,
  liveRegion: true,
  child: Text(
    selectedOcc != null
        ? 'Ocorrência ${selectedOcc.protocol} selecionada: ${selectedOcc.title}'
        : 'Nenhuma ocorrência selecionada.',
    style: const TextStyle(fontSize: 0, height: 0), // or visually hidden Offstage-free text
  ),
)
```
*(Alternatively, display a visible compact status line in the inspector header wrapped in `Semantics(container: true, liveRegion: true)`.)*

---

## Medium Severity

### 4. Color-Only Status Differentiation on Map Markers and Legend Color Mismatch
- **File**: [`admin_operational_map_screen.dart#L140-L151`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart#L140-L151), [`zela_map.dart#L353-L375`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L353-L375), [`#L506-L520`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L506-L520)
- **Category**: Visual and Color Contrast (WCAG 2.1 SC 1.4.1 Use of Color)
- **Defect**:
  1. `_TeardropMarkerPainter` draws the identical `!` glyph for `Recebida / Triagem` (blue), `Em execução / Agendada` (yellow), and `Suspensa / Encerrada` (slate gray), relying exclusively on color to convey status.
  2. The legend in `AdminOperationalMapScreen` uses `tokens.warning` (`#B45309`) for `'Em execução / Agendada'` and `tokens.success` (`#047857`) for `'Resolvida'`, whereas `ZelaMapCanvas` paints `tokens.accentYellow` (`#FFC107`) and `Color(0xFF16A34A)`. Additionally, closed/suspended pins (`#475569`) shown when `_onlyOpen` is `false` have no legend entry.
- **Code Fix**: Differentiate non-resolved marker glyphs in `_TeardropMarkerPainter` (e.g., clock/progress arc for in-execution/scheduled, `×` for closed/suspended, `!` for received/triage) and align `_MapLegendDot` colors with `ZelaMapCanvas`, conditionally showing `'Encerrada / Suspensa'` when `!_onlyOpen`.

### 5. Redundant / Conflicting Semantic Labels on Map Controls and Pins
- **File**: [`zela_map.dart#L307-L311`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L307-L311), [`#L383-L391`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L383-L391), [`#L415-L419`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L415-L419)
- **Category**: Semantics and Screen Readers
- **Defect**:
  - `_MapControlCircleButton` wraps `Tooltip(message: tooltip)` in `Semantics(button: true, label: tooltip)`, causing screen readers to announce the tooltip string twice.
  - The recenter button wraps `Tooltip(message: 'Centralizar mapa')` inside `Semantics(label: 'Centralizar mapa em Itaperuna')`, producing conflicting/duplicate announcements.
  - Occurrence markers wrap `AppPressable(semanticLabel: 'Ocorrência ${occ.protocol}: ${occ.title}')` inside `Tooltip(message: occ.title)`, repeating the title.
- **Code Fix**: Set `excludeFromSemantics: true` on `Tooltip` when an explicit `Semantics` / `AppPressable` label is provided:
```dart
Tooltip(
  message: tooltip,
  excludeFromSemantics: true,
  child: Semantics(
    button: true,
    label: tooltip,
    ...
  ),
)
```

### 6. Text Truncation Under Large Text Scaling (`maxLines: 1` & Fixed `width: 240`)
- **File**: [`admin_operational_map_screen.dart#L53-L54`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart#L53-L54), [`#L337-L348`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart#L337-L348)
- **Category**: Text Scaling (WCAG 2.1 SC 1.4.4 Resize Text)
- **Defect**:
  1. In `"Destaques neste recorte"`, `occ.title` and `occ.normalizedAddress` are restricted to `maxLines: 1, overflow: TextOverflow.ellipsis`, truncating critical address and title text at larger system text scales.
  2. `DropdownButtonFormField` is constrained to a fixed `SizedBox(width: 240)` with `maxLines: 1` items, which does not adapt to larger font scales.
- **Code Fix**:
```dart
// Line 53: allow flexible width for larger text scales
ConstrainedBox(
  constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
  child: DropdownButtonFormField<String?>(...),
)

// Lines 337-348: allow up to 2 lines so text isn't aggressively clipped
Text(
  occ.title,
  maxLines: 2,
  overflow: TextOverflow.ellipsis,
  style: Theme.of(context).textTheme.titleSmall,
),
Text(
  occ.normalizedAddress,
  maxLines: 2,
  overflow: TextOverflow.ellipsis,
  style: Theme.of(context).textTheme.bodySmall,
),
```

### 7. Incomplete Automated Accessibility Test Coverage for Screen States
- **File**: [`widget_test.dart#L61`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L61), [`#L84-L114`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L84-L114)
- **Category**: Automated Accessibility Testing
- **Defect**: `widget_test.dart` only evaluates `AdminOperationalMapScreen` in its initial unselected state (`_selected == null`), and only runs `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` on Desktop Light (1.0x). The selected occurrence inspector state (`_selected != null`, which renders `IconButton`, `OccurrenceStatusBadge`, `PriorityBadge`, `AppAttachmentPreview`, and `FilledButton.icon`) and the empty filter state (`AppEmptyState`) are not tested against any accessibility guidelines.
- **Code Fix**: Add a widget test verifying all four guidelines on both the selected-occurrence state and empty-filter state:
```dart
testWidgets('AdminOperationalMapScreen A11y: selected & empty states',
    (tester) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.binding.setSurfaceSize(const Size(1280, 820));
    await tester.pumpWidget(
      _buildAdminHarness(
        screen: const AdminOperationalMapScreen(),
        theme: AppTheme.light,
      ),
    );
    await tester.pumpAndSettle();

    // Tap first highlight item to enter selected occurrence state
    await tester.tap(find.byType(AppPressable).last);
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

## Low Severity

### 8. Missing `header: true` Semantics on Inspector Section Headings
- **File**: [`admin_operational_map_screen.dart#L222-L225`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart#L222-L225), [`#L291-L294`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/map/presentation/admin_operational_map_screen.dart#L291-L294)
- **Category**: Semantics and Screen Readers (WCAG 2.1 SC 1.3.1 Info and Relationships)
- **Defect**: Unlike `AdminPageHeader`, the inspector pane section headings (`selectedOcc.protocol` and `'Destaques neste recorte'`) lack `Semantics(header: true)`, preventing screen reader users from navigating directly to the inspector pane via heading shortcuts.
- **Code Fix**:
```dart
Semantics(
  header: true,
  child: Text(
    'Destaques neste recorte',
    style: Theme.of(context).textTheme.titleMedium,
  ),
)
```
*(Apply the same `Semantics(header: true)` wrapper to `Text(selectedOcc.protocol, ...)` at line 222.)*

### 9. Map Focus Traversal Order Between Pins and Map Controls
- **File**: [`zela_map.dart#L157-L339`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L157-L339)
- **Category**: Focus and Keyboard Navigation (WCAG 2.1 SC 2.4.3 Focus Order)
- **Defect**: Inside `ZelaMapCanvas`'s `Stack`, `FlutterMap` (containing all interactive occurrence markers in `MarkerLayer`) precedes the zoom (`+`/`-`) and recenter buttons. Keyboard users must tab through every visible marker on the map before reaching the zoom or recenter controls.
- **Code Fix**: Wrap the `Stack` in `FocusTraversalGroup(policy: OrderedTraversalPolicy())` and assign `FocusTraversalOrder(order: NumericFocusOrder(...))` so zoom/recenter controls have a predictable traversal order relative to the marker layer.
