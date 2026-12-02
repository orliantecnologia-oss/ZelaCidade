# Accessibility (a11y) Audit Report — `FieldMapAndSyncScreen`

- **Target Page:** [field_map_and_sync_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_map_and_sync_screen.dart) (`FieldMapAndSyncScreen`)
- **Direct Custom Sub-widgets Audited:**
  - [zela_map.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart) (`ZelaMapCanvas`, `_MapControlCircleButton`, `_TeardropMarkerPainter`)
  - [app_card.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [app_state_views.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart) (`AppSkeletonList`, `AppErrorView`)
  - [app_pressable.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
- **Theme & Test Files Inspected:**
  - [app_brand_tokens.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
  - [widget_test.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart)

---

## Summary by Severity

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 3 |
| Medium | 3 |
| Low | 3 |

---

## Findings

### High

#### 1. Insufficient non-text contrast on default occurrence markers in Dark Mode (WCAG 1.4.11)
- **File:** [zela_map.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L345-L365) (Line 364)
- **Defect:** In `_buildOccurrenceMarker`, the fallback status branch uses `(primary, Colors.white, false)`. In dark mode, `Theme.of(context).colorScheme.primary` resolves to `AppColors.darkPrimary` (`#60A5FA`). Rendering `Colors.white` (`#FFFFFF`) over `#60A5FA` produces a contrast ratio of **2.54:1**, failing the WCAG 1.4.11 minimum **3:1** requirement for graphical objects and UI components.
- **Code Fix:**
```dart
// In _buildOccurrenceMarker (zela_map.dart:347, 364)
final colorScheme = Theme.of(context).colorScheme;
final primary = colorScheme.primary;
final onPrimary = colorScheme.onPrimary;
// ...
_ => (primary, onPrimary, false),
```

#### 2. Color-only status differentiation on map occurrence markers (WCAG 1.4.1)
- **File:** [zela_map.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L353-L365) (Lines 353–365, 506–519)
- **Defect:** `_TeardropMarkerPainter` only distinguishes `resolved` (drawn with a checkmark) from all other statuses (drawn with an identical `!` exclamation glyph). Active/scheduled/in-execution occurrences (yellow), closed/suspended occurrences (gray), and newly submitted occurrences (blue) are distinguished **solely by color**, preventing colorblind users from identifying occurrence states without tapping each marker. Additionally, the marker's `semanticLabel` (`'Ocorrência ${occ.protocol}: ${occ.title}'`) omits the occurrence status.
- **Code Fix:**
```dart
// 1. Include status in semanticLabel in _buildOccurrenceMarker:
semanticLabel: 'Ocorrência ${occ.protocol}, ${occ.status.label}: ${occ.title}',

// 2. Pass an enum/glyph variant to _TeardropMarkerPainter (e.g., check for resolved,
// horizontal dash for closed/suspended, clock/dot for in-progress, exclamation for new)
// so each status group has a distinct non-color visual cue.
```

#### 3. `FieldMapAndSyncScreen` missing from automated accessibility tests
- **File:** [widget_test.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart#L54-L90) (Lines 54–58)
- **Defect:** The automated accessibility gate (`textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, dark theme contrast, and `textScale: 2.0`) tests `FieldLoginScreen`, `FieldHomeScreen`, and `WorkOrderDetailScreen`, but omits `FieldMapAndSyncScreen`. Regressions in contrast, tap targets, or semantic labels on this screen are not caught in CI.
- **Code Fix:**
```dart
// In widget_test.dart:54-58
for (final entry in <(String, Widget)>[
  ('field_login', const FieldLoginScreen()),
  ('field_home', const FieldHomeScreen()),
  ('field_wo_detail', const WorkOrderDetailScreen(workOrderId: 'wo-1')),
  ('field_map_sync', const FieldMapAndSyncScreen()),
]) {
```

---

### Medium

#### 4. Redundant and conflicting semantic labels on map controls and markers (WCAG 4.1.2)
- **File:** [zela_map.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L307-L312) (Lines 307–312, 383–391, 415–420)
- **Defect:**
  - `_MapControlCircleButton` wraps `Tooltip(message: tooltip)` inside `Semantics(button: true, label: tooltip)`, causing screen readers to announce the same label twice (`"Aproximar mapa, Aproximar mapa"`).
  - The recenter button wraps `Tooltip(message: 'Centralizar mapa')` inside `Semantics(button: true, label: 'Centralizar mapa em Itaperuna')`, producing conflicting/duplicate labels.
  - Occurrence markers wrap `AppPressable(semanticLabel: 'Ocorrência ${occ.protocol}: ${occ.title}')` inside `Tooltip(message: occ.title)`, duplicating `occ.title` in the semantics tree.
- **Code Fix:**
```dart
// On Tooltip widgets wrapped by explicit Semantics / AppPressable:
Tooltip(
  message: tooltip,
  excludeFromSemantics: true,
  child: ...,
)
```

#### 5. Missing `Semantics(header: true)` on section heading (WCAG 1.3.1, 2.4.10)
- **File:** [field_map_and_sync_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_map_and_sync_screen.dart#L88-L94) (Lines 88–94)
- **Defect:** The section heading `'Sincronização pendente (${pending.length})'` is rendered as a plain `Text` without `Semantics(header: true)`. Screen reader users navigating by headings (VoiceOver rotor / TalkBack headings) cannot jump directly to the pending synchronization queue.
- **Code Fix:**
```dart
Semantics(
  header: true,
  child: Text(
    'Sincronização pendente (${pending.length})',
    style: Theme.of(context).textTheme.titleMedium?.tabular,
  ),
),
```

#### 6. Suboptimal focus traversal order inside `ZelaMapCanvas` (WCAG 2.4.3)
- **File:** [zela_map.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L133-L339) (Lines 133–339)
- **Defect:** Inside the `Stack`, `FlutterMap` (which contains all focusable `AppPressable` occurrence markers) appears before the Zoom In, Zoom Out, and Recenter buttons. Keyboard and switch-access users must tab through every occurrence pin on the map before reaching the top-right zoom controls.
- **Code Fix:**
```dart
// Wrap the Stack in FocusTraversalGroup(policy: OrderedTraversalPolicy())
// and wrap map controls and FlutterMap with FocusTraversalOrder:
FocusTraversalGroup(
  policy: OrderedTraversalPolicy(),
  child: Stack(
    children: [
      // ...
      FocusTraversalOrder(
        order: const NumericFocusOrder(2),
        child: FlutterMap(...),
      ),
      if (widget.interactive && widget.showZoomControls)
        Positioned(
          top: 10,
          right: 10,
          child: FocusTraversalOrder(
            order: const NumericFocusOrder(1),
            child: Column(...),
          ),
        ),
      // Recenter button with NumericFocusOrder(3)
    ],
  ),
)
```

---

### Low

#### 7. `Semantics` wrapper on `FlutterMap` lacks `container: true` (WCAG 4.1.2)
- **File:** [zela_map.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L158-L162) (Lines 158–162)
- **Defect:** `Semantics(label: ...)` wrapping `FlutterMap` does not set `container: true` or `explicitChildNodes: true`, which can cause the map label to merge with descendant semantics nodes rather than forming a clean container boundary.
- **Code Fix:**
```dart
Semantics(
  container: true,
  explicitChildNodes: true,
  label: widget.interactive
      ? 'Mapa interativo de ocorrências em Itaperuna'
      : 'Mapa da localização da ocorrência',
  child: FlutterMap(...),
)
```

#### 8. No screen-reader live-region confirmation when recentering the map (WCAG 4.1.3)
- **File:** [field_map_and_sync_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_map_and_sync_screen.dart#L60-L62) (Lines 60–62)
- **Defect:** `onRecenter` only triggers `HapticFeedback.lightImpact()`, providing no spoken/live-region confirmation to screen reader users that the map viewport was reset.
- **Code Fix:**
```dart
// Maintain a polite status message or show a brief status update inside a
// Semantics(container: true, liveRegion: true, child: Text(...)) widget when recentered.
```

#### 9. Privacy pill text truncation risk at high text scale factors (WCAG 1.4.4)
- **File:** [zela_map.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L285-L296) (Lines 290–291)
- **Defect:** The privacy/coordinate pill inside `ZelaMapCanvas` uses `maxLines: 2, overflow: TextOverflow.ellipsis`. At large system text scale factors (`>= 2.5x`), `'Coordenada operacional precisa'` may truncate with an ellipsis.
- **Code Fix:**
```dart
Flexible(
  child: Text(
    widget.usePublicCoordinates
        ? 'Localização aproximada (Privacidade ativa)'
        : 'Coordenada operacional precisa',
    style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: tokens.textPrimary,
        ),
  ),
),
```

---

## Passing Checks
- **Tap Targets:** All interactive controls on `FieldMapAndSyncScreen` (`ListTile` rows) and `ZelaMapCanvas` (`_MapControlCircleButton` 48x48, recenter `Ink` 48x48, `AppPressable` markers `minSize: 48`) meet the 48x48dp Android and 44x44pt iOS/Web target size guidelines.
- **Text Scaling (Screen Body):** `FieldMapAndSyncScreen` does not hardcode `textScaleFactor` or constrain `ListTile` / `AppCard` text heights; `AppSkeletonList` and `AppErrorView` handle reduced motion (`MediaQuery.disableAnimationsOf`) and live regions (`Semantics(container: true, liveRegion: true)`).
