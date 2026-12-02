# Accessibility (a11y) Audit Report — `ReportOccurrenceScreen`

- **Target:** [`report_occurrence_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart) (`ReportOccurrenceScreen`)
- **Related Sub-Widgets & Theme Inspected:**
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart) (`AppAttachmentPreview`)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart) (`ZelaMapCanvas`)
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart) (`InstitutionalBanner`)
  - [`zela_brand.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_brand.dart) (`CristoEmblemIllustration`)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) & [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart)

---

## Executive Summary

| Severity | Count |
| --- | ---: |
| Critical | 0 |
| High | 5 |
| Medium | 6 |
| Low | 3 |
| **Total** | **14** |

`ReportOccurrenceScreen` already incorporates several strong accessibility foundations: `AppPressable` provides 48x48dp hit targets, keyboard activation (`Enter`/`Space`), and focus rings; `AppAttachmentPreview` and `CristoEmblemIllustration` manage image semantics cleanly; `ZelaMapCanvas` uses 48x48dp zoom/recenter controls; and `widget_test.dart` runs all four Flutter accessibility guidelines on Step 0.

However, **important defects remain in interactive states not covered by the current test** (attached photos, Step 1, Step 2, and the Success Screen), particularly around tap target sizing (`44x44` on photo removal), text scaling (`26x26` stepper circles, `maxLines: 1` labels, `width: 112` review labels), missing `selected` / `header` / `liveRegion` semantics, and focus management across wizard steps.

---

## High Severity Findings

### 1. Photo removal `IconButton` is smaller than Android's 48x48dp minimum tap target
- **Category:** Tap Targets (`androidTapTargetGuideline`)
- **Location:** [`report_occurrence_screen.dart:774-787`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L774-L787)
- **Defect:** The remove-photo `IconButton` sets `minimumSize: const Size(44, 44)`. While 44x44 meets iOS/WCAG minimums, it violates Android's 48x48dp minimum tap target guideline (`androidTapTargetGuideline`). This was not caught by `widget_test.dart` because `_photos` is empty in the initial Step 0 test.
- **Fix:** Increase `minimumSize` to `const Size(48, 48)` (or remove the override so Material's 48x48 default applies):
```dart
IconButton(
  style: IconButton.styleFrom(
    backgroundColor: Colors.black54,
    foregroundColor: Colors.white,
    minimumSize: const Size(48, 48),
    padding: const EdgeInsets.all(6),
  ),
  tooltip: 'Remover foto ${i + 1}',
  icon: const Icon(LucideIcons.x, size: 15),
  onPressed: () {
    HapticFeedback.selectionClick();
    setState(() => _photos.removeAt(i));
  },
)
```

### 2. Stepper `_CircleStepItem` clips at large text scales and lacks semantic state
- **Category:** Text Scaling & Semantics / Screen Readers
- **Location:** [`report_occurrence_screen.dart:400-425`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L400-L425), [`report_occurrence_screen.dart:1353-1443`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1353-L1443)
- **Defect:**
  1. `_CircleStepItem` places `Text('${index + 1}')` inside a fixed `Container(width: 26, height: 26)` and `SizedBox(height: 28)`. When system text scaling increases (e.g., `2.0x`), the step number can clip or overflow.
  2. The step label (`'Categoria'`, `'Localização'`, `'Confirmação'`) uses `maxLines: 1, overflow: TextOverflow.ellipsis`, causing truncation on narrow screens at large text scales.
  3. Screen readers hear disconnected fragments (`"1"`, `"Categoria"`, `"2"`, `"Localização"`) without knowing which step is active or completed (`LucideIcons.check` has no semantic label).
- **Fix:** Replace the fixed `26x26` / `height: 28` constraints with `ConstrainedBox(minWidth: 26, minHeight: 26)` (or scale the circle with `MediaQuery.textScalerOf(context)`), allow up to 2 lines without ellipsis, and wrap each step item in `Semantics` + `ExcludeSemantics`:
```dart
final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.8);
final circleSize = 26.0 * scale;
final statusText = completed
    ? 'concluída'
    : (index == current ? 'etapa atual' : 'pendente');

return Expanded(
  child: Semantics(
    selected: index == current,
    label: 'Etapa ${index + 1} de 3: $label, $statusText',
    child: ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: circleSize + 2,
            child: Row(
              children: [
                Expanded(
                  child: showLeftLine
                      ? Container(
                          height: 2.5,
                          color: reached ? primary : tokens.borderSubtle,
                        )
                      : const SizedBox.shrink(),
                ),
                Container(
                  width: circleSize,
                  height: circleSize,
                  decoration: BoxDecoration(
                    color: reached ? primary : tokens.surfaceMuted,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: reached ? primary : tokens.borderSubtle,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: completed
                      ? Icon(LucideIcons.check, size: 13 * scale, color: onPrimary)
                      : Text(
                          '${index + 1}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: reached ? onPrimary : tokens.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                ),
                Expanded(
                  child: showRightLine
                      ? Container(
                          height: 2.5,
                          color: index < current ? primary : tokens.borderSubtle,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: reached ? primary : tokens.textSecondary,
                  fontWeight: reached ? FontWeight.w700 : FontWeight.w500,
                ),
          ),
        ],
      ),
    ),
  ),
);
```

### 3. `_ReviewRow` uses hardcoded `width: 112` on label text
- **Category:** Text Scaling
- **Location:** [`report_occurrence_screen.dart:1454-1474`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1454-L1474)
- **Defect:** `_ReviewRow` constrains the label `Text` to `SizedBox(width: 112)`. At large text scales (e.g., `2.0x`), labels like `"Fotos anexadas"` or `"Referência"` wrap into narrow multi-line columns and squeeze the adjacent `Expanded` value column.
- **Fix:** Switch to a vertical label-over-value layout when `textScale >= 1.4`:
```dart
@override
Widget build(BuildContext context) {
  final isLargeText = MediaQuery.textScalerOf(context).scale(1.0) >= 1.4;
  final labelWidget = Text(
    label,
    style: Theme.of(context).textTheme.bodySmall,
  );
  final valueWidget = Text(
    value,
    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.tokens.textPrimary,
          fontWeight: FontWeight.w500,
        ),
  );

  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: MergeSemantics(
      child: isLargeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [labelWidget, const SizedBox(height: 2), valueWidget],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 112, child: labelWidget),
                Expanded(child: valueWidget),
              ],
            ),
    ),
  );
}
```

### 4. Category cards do not expose `selected` state to screen readers
- **Category:** Semantics and Screen Readers
- **Location:** [`report_occurrence_screen.dart:612-624`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L612-L624), [`app_pressable.dart:78-82`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L78-L82)
- **Defect:** `AppPressable` is given `semanticLabel: 'Categoria ${cat.name}'`, and `AppPressable` creates `Semantics(button: true, enabled: isInteractive, label: widget.semanticLabel)` without a `selected` parameter. Screen reader users cannot tell which category is currently selected.
- **Fix:** Add an optional `bool? selected` property to `AppPressable` (passing `selected: widget.selected` to `Semantics`) or include the selection state in `semanticLabel` in `report_occurrence_screen.dart`:
```dart
AppPressable(
  key: ValueKey(cat.id),
  borderRadius: 16,
  semanticLabel: 'Categoria ${cat.name}${selected ? ', selecionada' : ''}',
  onTap: () { ... },
  ...
)
```

### 5. Automated accessibility tests only cover Step 0 initial state
- **Category:** Automated Accessibility Testing
- **Location:** [`widget_test.dart:163-169`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L163-L169)
- **Defect:** `widget_test.dart` runs `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` only on the initial Step 0 render (with 0 photos). Step 0 with attached photos (hiding the 44x44 `IconButton` defect), the photo picker sheet, Step 1 (`ZelaMapCanvas`, `_nearbyMatches` card, form fields, optional details), Step 2 (`_ReviewRow`, `InstitutionalBanner`), and the Success Screen are completely untested for a11y guidelines and `textScale: 2.0`.
- **Fix:** Add widget tests that advance through Steps 1, 2, and the Success Screen (and open the photo picker / optional details) and assert `meetsGuideline(...)` and `textScale: 2.0` on each state.

---

## Medium Severity Findings

### 6. Duplicate `"Apoiar"` buttons lack context and nearby matches lack a live region
- **Category:** Semantics and Screen Readers
- **Location:** [`report_occurrence_screen.dart:913-975`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L913-L975)
- **Defect:**
  1. When `_nearbyMatches` renders up to 2 matches, each row has an `OutlinedButton.icon` labeled `'Apoiar'`. Screen reader users navigating by buttons hear identical `"Apoiar"` labels with no indication of which occurrence they will support.
  2. Because `_nearbyMatches` is populated asynchronously after GPS capture or map tap, screen reader users receive no announcement when potential duplicates appear.
- **Fix:** Wrap the alert banner header in `Semantics(container: true, liveRegion: true, ...)` and give each `"Apoiar"` button a contextual semantic label:
```dart
Semantics(
  container: true,
  liveRegion: true,
  child: Row(
    children: [
      Icon(LucideIcons.layers, size: 17, color: tokens.warning),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          'Possível problema já registrado próximo daqui',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: tokens.warning,
              ),
        ),
      ),
    ],
  ),
)
```
```dart
Semantics(
  button: true,
  label: 'Apoiar ocorrência ${match.protocol}, ${match.title}',
  excludeSemantics: true,
  child: OutlinedButton.icon(
    onPressed: () async { ... },
    icon: const Icon(LucideIcons.thumbsUp, size: 15),
    label: const Text('Apoiar'),
  ),
)
```

### 7. Section headings lack `Semantics(header: true)` and step transitions do not manage focus
- **Category:** Semantics / Focus and Keyboard Navigation
- **Location:** [`report_occurrence_screen.dart:484-503`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L484-L503), [`report_occurrence_screen.dart:588-593`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L588-L593), [`report_occurrence_screen.dart:882-885`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L882-L885), [`report_occurrence_screen.dart:1150-1153`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1150-L1153), [`report_occurrence_screen.dart:1266-1272`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1266-L1272)
- **Defect:** None of the step headings (`'O que aconteceu?'`, `'Localização no mapa'`, `'Revise antes de enviar'`, `'Ocorrência registrada!'`) are marked with `Semantics(header: true)`. Additionally, when advancing or returning between steps, focus remains at the bottom `"Continuar"`/`"Voltar"` button rather than moving to the new step's heading or content.
- **Fix:** Wrap each step heading with `Semantics(header: true, child: Text(...))` (and optionally request focus on a step heading `FocusNode` inside `WidgetsBinding.instance.addPostFrameCallback` after `_step` changes).

### 8. Category card and `"Adicionar"` photo button risk text truncation at large scales
- **Category:** Text Scaling
- **Location:** [`report_occurrence_screen.dart:678-696`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L678-L696), [`report_occurrence_screen.dart:826-834`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L826-L834)
- **Defect:**
  - Category card labels use `maxLines: 2, overflow: TextOverflow.ellipsis` with hardcoded `fontSize: 11.5`. Just below the `1.55` text-scale threshold for switching to 2 columns, longer category names can truncate.
  - The `"Adicionar"` photo label uses `maxLines: 1, overflow: TextOverflow.ellipsis`, which can truncate at `2.0x+` scaling.
- **Fix:** Remove `overflow: TextOverflow.ellipsis` and allow `maxLines: 3` on category labels (since `IntrinsicHeight` already allows vertical growth) and `maxLines: 2` without ellipsis on `'Adicionar'`.

### 9. Duplicate match `Row` can squish text at large text scales
- **Category:** Text Scaling
- **Location:** [`report_occurrence_screen.dart:937-971`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L937-L971)
- **Defect:** Each match item places an `Expanded` `Column` next to an `OutlinedButton.icon('Apoiar')` in a `Row`. At `2.0x` text scaling, the button's width squeezes the title and support count into a very narrow column.
- **Fix:** When `MediaQuery.textScalerOf(context).scale(1.0) >= 1.4`, stack the `"Apoiar"` button below the text `Column` instead of side-by-side in a `Row`.

### 10. Add-photo `InkWell` does not exclude redundant child text and lacks an explicit focus ring
- **Category:** Semantics / Focus and Keyboard Navigation
- **Location:** [`report_occurrence_screen.dart:793-839`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L793-L839)
- **Defect:** `Semantics(button: true, label: 'Adicionar foto da ocorrência')` wraps `InkWell` whose child contains `Text('Adicionar')` without `ExcludeSemantics`. This can produce redundant/concatenated announcements (`"Adicionar foto da ocorrência, Adicionar"`). It also lacks the high-contrast focus ring used by `AppPressable`.
- **Fix:** Use `AppPressable` (matching the category cards) or wrap the inner `Container` in `ExcludeSemantics`:
```dart
AppPressable(
  borderRadius: 14,
  semanticLabel: 'Adicionar foto da ocorrência',
  onTap: () => _openPhotoPickerSheet(context),
  child: Container(
    constraints: const BoxConstraints(minWidth: 112, minHeight: 88),
    ...
  ),
)
```

### 11. `ChoiceChip` and `ActionChip` tap targets shrink on Desktop/Web
- **Category:** Tap Targets
- **Location:** [`report_occurrence_screen.dart:737`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L737), [`report_occurrence_screen.dart:1028`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1028), [`report_occurrence_screen.dart:1065`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1065), [`app_theme.dart:244-251`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L244-L251)
- **Defect:** `chipTheme` in `app_theme.dart` does not set `materialTapTargetSize: MaterialTapTargetSize.padded` (and `ThemeData` uses `VisualDensity.standard`). On Desktop/Web targets (which this app explicitly supports via `AppScrollBehavior` and `kIsWeb` page transitions), Flutter defaults chips to `shrinkWrap`, making them ~35dp tall—below the 44x44px WCAG target size.
- **Fix:** Set `materialTapTargetSize: MaterialTapTargetSize.padded` on the `ChoiceChip` / `ActionChip` widgets (or globally in `ThemeData.materialTapTargetSize`).

---

## Low Severity Findings

### 12. `_ReviewRow` label and value are announced as separate nodes
- **Category:** Semantics and Screen Readers
- **Location:** [`report_occurrence_screen.dart:1454-1474`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1454-L1474)
- **Defect:** Screen readers require two separate swipes to read each review field (`"Bairro"` then `"Centro"`).
- **Fix:** Wrap the row/column in `MergeSemantics` (included in the fix for Finding #3).

### 13. Required asterisk (`*`) and generated protocol `SelectableText` lack semantic clarification
- **Category:** Semantics and Screen Readers
- **Location:** [`report_occurrence_screen.dart:1014`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1014), [`report_occurrence_screen.dart:1292-1298`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L1292-L1298)
- **Defect:**
  - `labelText: 'Endereço ou rua aproximada *'` uses `*` without a legend or semantic hint explaining it is required.
  - `SelectableText(created.protocol)` reads only the raw protocol string without labeling it as the generated protocol number.
- **Fix:** Use `'Endereço ou rua aproximada (obrigatório)'` (or add a `Semantics(hint: 'Campo obrigatório')`) and wrap `SelectableText` with `Semantics(label: 'Protocolo gerado: ${created.protocol}', child: ...)`.

### 14. Map adjustment instruction assumes touch/pointer input
- **Category:** Focus and Keyboard Navigation
- **Location:** [`report_occurrence_screen.dart:894-897`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/report/presentation/report_occurrence_screen.dart#L894-L897)
- **Defect:** `'Toque no mapa para ajustar o marcador exato do problema.'` assumes pointer/touch input, whereas `FlutterMap` tap coordinates are not reachable via keyboard alone (keyboard users must rely on `'Usar GPS'` or the `'Bairro'` dropdown).
- **Fix:** Clarify the helper text to mention the accessible alternatives: `'Toque no mapa, use o GPS ou selecione o bairro abaixo para ajustar o local.'`
