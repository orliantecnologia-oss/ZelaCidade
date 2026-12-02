# Accessibility (a11y) Audit Report — `WorkOrderDetailScreen`

- **Target Page:** [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart) (`WorkOrderDetailScreen`)
- **Related Sub-Widgets & Theme Files Inspected:**
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart) (`WorkOrderStatusBadge`, `PriorityBadge`)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart) (`AppAttachmentPreview`)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart) (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
  - [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart) (`ZelaMapCanvas`)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) & [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart)

---

## Summary by Severity

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 1 |
| Medium | 3 |
| Low | 3 |

### Category Checklist Overview
1. **Semantics & Screen Readers:** Good baseline (`WorkOrderStatusBadge`, `PriorityBadge`, `AppSkeletonList`, `AppErrorView`, `AppEmptyState`, `CheckboxListTile`, and `AppAttachmentPreview` all provide meaningful labels). Minor/medium gaps in missing `Semantics(header: true)` on some sections, nested map semantics in `ZelaMapCanvas`, and redundant evidence stage text.
2. **Tap Targets:** Compliant. `FilledButton` (`48x50`), `OutlinedButton` (`48x48`), `TextButton` (`48x48`), `CheckboxListTile`, and lightbox `IconButton` all meet Android (48x48 dp) and iOS/Web (44x44 dp) guidelines.
3. **Visual & Color Contrast:** Compliant across Light and Dark themes (`AppColors` / `AppBrandTokens` meet WCAG AA 4.5:1 for normal text). Status/priority badges and evidence stage indicators use multi-signal encoding (icon + text + color).
4. **Text Scaling:** `WorkOrderDetailScreen` adapts `'Foto Antes'`/`'Foto Depois'` layout using `MediaQuery.textScalerOf(context)` and wraps action buttons with `Wrap`, **but** the header `Row` truncates `osNumber • occurrenceProtocol` at `maxLines: 1`, and `AppAttachmentPreview` truncates labels in lightbox/seeded cards.
5. **Focus & Keyboard Navigation:** `AppTheme` defines explicit `WidgetState.focused` borders for buttons and inputs, and `_reportImpediment` sets `autofocus: true`. However, `AppAttachmentPreview`'s `InkWell` focus highlight is occluded by its opaque child.
6. **Automated Accessibility Testing:** `widget_test.dart` runs `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` for `WorkOrderDetailScreen` in Light mode, plus `textContrastGuideline` in Dark mode and exception-free rendering at `textScale: 2.0`, but leaves Dark/scaled tap-target checks and dialog/state variants untested.

---

## Findings

### High

#### 1. OS Number & Protocol Truncation / Crowding in Header Row at Large Text Scales
- **Category:** Text Scaling (WCAG 1.4.4 Resize Text)
- **Location:** [`work_order_detail_screen.dart#L285-L301`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L285-L301)
- **Defect:** The summary card header places `Text('${wo.osNumber} • ${wo.occurrenceProtocol}', maxLines: 1, overflow: TextOverflow.ellipsis)` inside an `Expanded` inside a `Row` next to `WorkOrderStatusBadge(status: wo.status)`. When the user increases the system text scale factor (e.g., 1.5x–2.0x) on narrow mobile viewports, `WorkOrderStatusBadge` consumes most of the horizontal width and forces the OS number and occurrence protocol to truncate with an ellipsis (hiding critical identification data) or risk horizontal crowding.
- **Concrete Fix:** Replace the `Row` with a `Wrap` and remove `maxLines: 1` / `TextOverflow.ellipsis` so the identifier and status badge can reflow cleanly onto separate lines:

```dart
Wrap(
  spacing: 8,
  runSpacing: 6,
  alignment: WrapAlignment.spaceBetween,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    Text(
      '${wo.osNumber} • ${wo.occurrenceProtocol}',
      style: Theme.of(context).textTheme.labelMedium?.tabular,
    ),
    WorkOrderStatusBadge(status: wo.status),
  ],
),
```

---

### Medium

#### 2. Occluded Keyboard Focus Indicator on Expandable `AppAttachmentPreview`
- **Category:** Focus and Keyboard Navigation (WCAG 2.4.7 Focus Visible)
- **Location:** [`app_image.dart#L192-L201`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart#L192-L201) (rendered at [`work_order_detail_screen.dart#L492-L495`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L492-L495))
- **Defect:** When `expandable: true`, `AppAttachmentPreview` wraps `visual` in an `InkWell`. In Flutter, `InkWell` paints its focus and hover highlights on the ancestor `Material` *beneath* its `child`. Because `visual` contains an opaque `Container(color: tokens.surfaceMuted)` / `Image` / `_seededEvidenceCard`, the focus highlight is completely hidden behind the child, leaving hardware-keyboard and switch-device users without a visible focus indicator.
- **Concrete Fix:** Render the `InkWell` in a `Material(type: MaterialType.transparency)` overlay inside a `Stack` above `visual` so focus and ripple effects are visibly painted on top of the image:

```dart
return Semantics(
  button: true,
  image: true,
  label: '${_semanticDescription()}. Toque para ampliar imagem.',
  child: ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: Stack(
      children: [
        ExcludeSemantics(child: visual),
        Positioned.fill(
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(borderRadius),
              onTap: () => _openLightbox(context),
            ),
          ),
        ),
      ],
    ),
  ),
);
```

#### 3. Duplicate / Nested Map Semantics Announcement in `ZelaMapCanvas`
- **Category:** Semantics and Screen Readers (WCAG 1.3.1, 4.1.2)
- **Location:** [`zela_map.dart#L158-L229`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L158-L229) (rendered at [`work_order_detail_screen.dart#L348-L358`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L348-L358))
- **Defect:** `ZelaMapCanvas` wraps `FlutterMap` in `Semantics(label: 'Mapa da localização da ocorrência')`, while the `selectedPin` `Marker` inside `FlutterMap` has its own `Semantics(label: 'Mapa com localização da ocorrência em <lat>, <lng>')`. Because the outer `Semantics` does not isolate or exclude redundant child map semantics, screen readers can announce "Mapa..." twice for the same non-interactive map preview.
- **Concrete Fix:** When `widget.interactive` is `false` (and no occurrence markers are interactive), wrap the `FlutterMap` subtree in `ExcludeSemantics` under a single descriptive `Semantics` node that includes the coordinates:

```dart
final mapLabel = widget.interactive
    ? 'Mapa interativo de ocorrências em Itaperuna'
    : widget.selectedPin != null
        ? 'Mapa com localização da ocorrência em '
            '${widget.selectedPin!.latitude.toStringAsFixed(4)}, '
            '${widget.selectedPin!.longitude.toStringAsFixed(4)}'
        : 'Mapa da localização da ocorrência';

// When !widget.interactive:
Semantics(
  image: true,
  label: mapLabel,
  child: ExcludeSemantics(
    child: FlutterMap(...),
  ),
)
```

#### 4. Incomplete Automated Accessibility Guideline Coverage in `widget_test.dart`
- **Category:** Automated Accessibility Testing
- **Location:** [`widget_test.dart#L57-L90`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart#L57-L90)
- **Defect:** `WorkOrderDetailScreen(workOrderId: 'wo-1')` is checked against all four Flutter a11y guidelines in `AppTheme.light` at `textScale: 1.0`, but:
  - `AppTheme.dark` only asserts `textContrastGuideline` (omitting `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline`).
  - `textScale: 2.0` only checks `expect(tester.takeException(), isNull)` without running `meetsGuideline(...)`.
  - Other screen states and modals (`wo.status.isDone`, `AppEmptyState` for unknown `workOrderId`, `_reportImpediment` dialog, `_submitForValidation` dialog, and `AppAttachmentPreview` lightbox) are not covered by `meetsGuideline` assertions.
- **Concrete Fix:** Expand `widget_test.dart` to run all four guidelines in Dark mode and at `textScale: 2.0`, and add a dedicated test for `WorkOrderDetailScreen` dialogs and empty/completed states:

```dart
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
```

---

### Low

#### 5. Missing `Semantics(header: true)` on OS Title and Section Headings
- **Category:** Semantics and Screen Readers (WCAG 1.3.1 Info and Relationships)
- **Location:**
  - [`work_order_detail_screen.dart#L303-L306`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L303-L306) (`wo.title`)
  - [`work_order_detail_screen.dart#L362-L365`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L362-L365) (`'Fotografias do cidadão'`)
  - [`work_order_detail_screen.dart#L504-L507`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L504-L507) (`'Registro de execução e materiais'`)
  - [`work_order_detail_screen.dart#L563-L566`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L563-L566) (`'Ações da equipe'`)
- **Defect:** Unlike `Checklist de execução` (line 372) and `Evidências operacionais` (line 410), these headings do not have `Semantics(header: true)`, preventing screen reader users from jumping between all major sections via heading navigation.
- **Concrete Fix:** Wrap each heading `Text` widget in `Semantics(header: true, child: ...)`:

```dart
Semantics(
  header: true,
  child: Text(
    'Ações da equipe',
    style: Theme.of(context).textTheme.titleMedium,
  ),
),
```

#### 6. Attachment Label Truncation in `AppAttachmentPreview` at Large Text Scales
- **Category:** Text Scaling (WCAG 1.4.4 Resize Text)
- **Location:** [`app_image.dart#L83-L94`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart#L83-L94) and [`app_image.dart#L266-L277`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart#L266-L277)
- **Defect:** The lightbox header uses `maxLines: 1, overflow: TextOverflow.ellipsis` for `attachment.label`, and `_seededEvidenceCard` constrains `attachment.label` to `maxLines: 2, overflow: TextOverflow.ellipsis` inside a fixed `AspectRatio` container. At large text scales (e.g., 2.0x), attachment labels are truncated.
- **Concrete Fix:** Allow `maxLines: 2` (or wrap) in the lightbox header and avoid clipping text inside `_seededEvidenceCard` by placing the label below the aspect-ratio box or allowing the container to grow when text scales up.

#### 7. Redundant Stage Announcement Above Evidence Previews
- **Category:** Semantics and Screen Readers
- **Location:** [`work_order_detail_screen.dart#L457-L495`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L457-L495)
- **Defect:** Each evidence item renders a visual stage label (`'Foto Depois'` / `'Foto Antes'`) in a `Row` immediately followed by `AppAttachmentPreview(attachment: ev, expandable: true)`, whose own semantic label already announces `'Foto depois do serviço: ...'` / `'Foto antes do serviço: ...'`, creating a slightly repetitive announcement for screen reader users.
- **Concrete Fix:** Wrap the decorative visual stage `Row` in `ExcludeSemantics` since `AppAttachmentPreview` already conveys the stage and full description to screen readers:

```dart
ExcludeSemantics(
  child: Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      // ...
    ),
  ),
),
```
