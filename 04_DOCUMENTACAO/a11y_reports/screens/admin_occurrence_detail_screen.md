# Accessibility (a11y) Audit Report — `AdminOccurrenceDetailScreen`

- **Target Screen**: [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart) (`AdminOccurrenceDetailScreen`)
- **Directly Inspected Sub-Widgets & Theme/Test Files**:
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart)
  - [`occurrence_timeline.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/occurrence_timeline.dart)
  - [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart)

---

## Summary by Category

| Category | Status | Notes |
| --- | --- | --- |
| 1. Semantics & Screen Readers | Issues Found | Unannounced comment validation error, missing `liveRegion` on pending changes banner, missing `header: true` on main/section titles, redundant `Semantics`+`Tooltip` on map controls |
| 2. Tap Targets | Issues Found | `ActionChip` quick-action buttons shrink below 44–48dp on Desktop/Web (`MaterialTapTargetSize.shrinkWrap` default); `FilledButton`/`OutlinedButton`/map controls meet 48x48 |
| 3. Visual & Color Contrast | Pass | Light & Dark mode tokens (`AppColors` / `AppBrandTokens`) meet >= 4.5:1 for normal text (e.g., `warning` `#B45309` on `warningLightBg` `#FFFBEB` ≈ 4.84:1; `darkTextMuted` `#94A3B8` on `darkSurface` `#131A2A` ≈ 6.78:1); status/priority/comments use icons and text alongside color |
| 4. Text Scaling | Issues Found | Comment header `Row` truncates author/visibility at large scales; fixed `height: 82` on attachment thumbnail strip; `maxLines: 1` ellipsis on dropdown items |
| 5. Focus & Keyboard Navigation | Issues Found | Missing `FocusNode` on `_commentCtrl` to focus on validation error; `FocusTraversalGroup` properly groups left/right columns on wide viewports |
| 6. Automated Accessibility Testing | Issues Found | `widget_test.dart` omits `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` in Dark mode and Mobile 1.3x runs, and does not test dialogs, error states, or `textScale >= 1.55` |

**Finding Counts**: Critical: 0 | High: 3 | Medium: 5 | Low: 3

---

## Findings

### Critical

_No critical findings identified._

---

### High

#### H1. Comment validation error is neither focused nor announced to screen readers
- **File**: [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L136-L142) (and [L987-L999](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L987-L999))
- **Category**: Semantics & Screen Readers / Focus & Keyboard Navigation (WCAG 3.3.1, 4.1.3)
- **Defect**: Unlike `_saveTriage`, which calls `_reasonFocusNode.requestFocus()` on validation failure, `_sendComment` sets `_commentError` when `body.length < 3` and triggers `HapticFeedback.heavyImpact()`, but does not move focus to the comment `TextField` and does not expose a `Semantics(liveRegion: true)` announcement. Screen reader users receive no spoken error feedback.
- **Concrete Fix**:
  Add a `_commentFocusNode` to `_AdminOccurrenceDetailScreenState` (and dispose it), attach it to the comment `TextField`, and request focus (or render a live-region error message) when validation fails:
  ```dart
  // In _AdminOccurrenceDetailScreenState:
  final _commentFocusNode = FocusNode();

  @override
  void dispose() {
    _commentFocusNode.dispose();
    // ...
    super.dispose();
  }

  // In _sendComment:
  if (body.length < 3) {
    await HapticFeedback.heavyImpact();
    setState(
      () => _commentError = 'Escreva a mensagem antes de gravar (mín. 3 caracteres).',
    );
    _commentFocusNode.requestFocus();
    return;
  }

  // In build (line 987):
  TextField(
    controller: _commentCtrl,
    focusNode: _commentFocusNode,
    // ...
  )
  ```

#### H2. Comment header `Row` truncates author name and visibility (`Interno` / `Público`) under text scaling
- **File**: [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L1023-L1041)
- **Category**: Text Scaling (WCAG 1.4.4, 1.4.10)
- **Defect**: Each comment card places `'${c.authorName} • ${c.isInternal ? 'Interno' : 'Público'}'` inside `Expanded(child: Text(..., maxLines: 1, overflow: TextOverflow.ellipsis))` alongside an unflexible `Text(AppFormatters.dateTime(c.createdAt))` in a `Row`. At larger system text scales (e.g., 1.5x–2.0x) on narrow viewports (390px), the author and `Interno`/`Público` indicator are truncated with ellipses.
- **Concrete Fix**:
  Replace the `Row` with a `Wrap` and remove `maxLines: 1` / `TextOverflow.ellipsis` so both the author/visibility label and timestamp wrap cleanly:
  ```dart
  Wrap(
    spacing: 8,
    runSpacing: 2,
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        '${c.authorName} • ${c.isInternal ? 'Interno' : 'Público'}',
        style: Theme.of(context).textTheme.labelMedium,
      ),
      Text(
        AppFormatters.dateTime(c.createdAt),
        style: Theme.of(context).textTheme.labelSmall?.tabular,
      ),
    ],
  ),
  ```

#### H3. Automated accessibility guidelines omitted in Dark mode and Mobile 1.3x test runs
- **File**: [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L93-L114)
- **Category**: Automated Accessibility Testing
- **Defect**: `widget_test.dart` runs `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` only in the Desktop Light (1280x820, 1.0x) pass. Both the Desktop Dark pass (lines 93–99) and the Mobile 390x844 `textScale: 1.3` pass (lines 101–113) only check `textContrastGuideline`, leaving mobile layout tap targets and scaled widget labels unverified.
- **Concrete Fix**:
  Run all four accessibility guidelines in the Dark mode and Mobile `textScale: 1.3` passes:
  ```dart
  // After Dark mode pump:
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

  // After Mobile 1.3x pump:
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  ```

---

### Medium

#### M1. Fixed `height: 82` on horizontal attachment thumbnail strip
- **File**: [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L633-L648)
- **Category**: Text Scaling (WCAG 1.4.4)
- **Defect**: The secondary attachments `ListView` is constrained to `SizedBox(height: 82)` with items of `width: 116` and `aspectRatio: 1.4` (`116 / 1.4 = 82.86`). When an attachment renders `_fallbackTile` or `_seededEvidenceCard` (`app_image.dart:249-299`), text inside the 82px-tall box can clip or overflow at increased text scales.
- **Concrete Fix**:
  Use `SingleChildScrollView(scrollDirection: Axis.horizontal)` with a `Row` (avoiding a fixed height) or increase/scale the container height using `MediaQuery.textScalerOf(context).scale(...)`:
  ```dart
  SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (var idx = 1; idx < occ.attachments.length; idx++) ...[
          if (idx > 1) const SizedBox(width: 8),
          SizedBox(
            width: 116,
            child: AppAttachmentPreview(
              attachment: occ.attachments[idx],
              aspectRatio: 1.4,
              borderRadius: 10,
            ),
          ),
        ],
      ],
    ),
  ),
  ```

#### M2. `ActionChip` quick-actions can fall below 44–48dp tap target height on Desktop/Web
- **File**: [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L796-L830)
- **Category**: Tap Targets (WCAG 2.5.5 / 2.5.8)
- **Defect**: The `'Encaminhar ao setor'` and `'Pedir detalhe ao cidadão'` `ActionChip`s do not set `materialTapTargetSize: MaterialTapTargetSize.padded`. On Desktop/Web targets (which `03_PAINEL_ADMINISTRATIVO` supports), `ThemeData.materialTapTargetSize` defaults to `shrinkWrap`, leaving the chip height (~33px) below the 44x44 / 48x48 minimum target guideline.
- **Concrete Fix**:
  Set `materialTapTargetSize: MaterialTapTargetSize.padded` on both `ActionChip`s (or in `AppTheme.chipTheme`):
  ```dart
  ActionChip(
    materialTapTargetSize: MaterialTapTargetSize.padded,
    avatar: Icon(
      LucideIcons.send,
      size: 14,
      color: Theme.of(context).colorScheme.primary,
    ),
    label: const Text('Encaminhar ao setor'),
    onPressed: () { /* ... */ },
  ),
  ```

#### M3. `DropdownMenuItem` labels force `maxLines: 1` with ellipsis
- **File**: [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L210) (also [L239](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L239), [L352](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L352), [L845](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L845), [L876](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L876), [L899](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L899))
- **Category**: Text Scaling (WCAG 1.4.4)
- **Defect**: All `DropdownButtonFormField` items in the triage form and dialogs (`_openCreateWorkOrderDialog`, `_openDuplicateDialog`) constrain `Text` with `maxLines: 1, overflow: TextOverflow.ellipsis`. At high text scales, long status, category, or department names are truncated, making options harder to distinguish.
- **Concrete Fix**:
  Allow wrapping inside the dropdown menu (`maxLines: 2` or removing `maxLines`/`overflow` while providing `selectedItemBuilder` with ellipsis only for the closed button if needed):
  ```dart
  child: Text(
    '${d.acronym} • ${d.name}',
    softWrap: true,
  ),
  ```

#### M4. Dynamic pending-changes banner lacks `Semantics(liveRegion: true)`
- **File**: [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L928-L955)
- **Category**: Semantics & Screen Readers (WCAG 4.1.3)
- **Defect**: When a user modifies a dropdown or clicks a quick-action chip, the warning banner `'Alterações pendentes — clique abaixo para salvar a triagem.'` appears dynamically without a live region, so screen reader users are not notified of the unsaved state change.
- **Concrete Fix**:
  Wrap the banner in `Semantics(container: true, liveRegion: true, child: ...)`:
  ```dart
  if (_hasPendingTriageChanges(occ)) ...[
    const SizedBox(height: 10),
    Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        // existing decoration and Row
      ),
    ),
  ],
  ```

#### M5. Automated tests do not cover dialogs, error/validation states, or `textScale >= 1.55`
- **File**: [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L51-L119)
- **Category**: Automated Accessibility Testing
- **Defect**: The test suite only checks the default loaded state of `AdminOccurrenceDetailScreen` at `1.0x` and `1.3x` text scales. It does not exercise the Work Order dialog, Duplicate Link dialog, Photo Lightbox, validation errors, or `textScale >= 1.55` (where `OccurrenceTimelineView` switches to its vertical layout).
- **Concrete Fix**:
  Add a dedicated widget test for `AdminOccurrenceDetailScreen` that opens dialogs, triggers `_sendComment` / `_saveTriage` validation errors, tests `textScale: 2.0`, and asserts `meetsGuideline(...)` on each state.

---

### Low

#### L1. Missing `Semantics(header: true)` on main occurrence title and photo/AI section titles
- **File**: [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L576) (also [L620](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L620), [L671](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L671))
- **Category**: Semantics & Screen Readers (WCAG 1.3.1)
- **Defect**: While `'Histórico completo (visão interna)'`, `'Classificação e Encaminhamento'`, and `'Comunicação e Notas'` use `Semantics(header: true)`, the primary occurrence title (`occ.title`, `headlineSmall`) and the photo/AI card titles do not.
- **Concrete Fix**:
  Wrap `Text(occ.title, ...)` and the section titles in `Semantics(header: true, child: ...)`:
  ```dart
  Semantics(
    header: true,
    child: Text(occ.title, style: Theme.of(context).textTheme.headlineSmall),
  ),
  ```

#### L2. Redundant `Semantics` + `Tooltip` labels on `ZelaMapCanvas` control buttons
- **File**: [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L307-L312) (also [L415-L420](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L415-L420))
- **Category**: Semantics & Screen Readers
- **Defect**: `_MapControlCircleButton` and the recenter button wrap `Tooltip(message: tooltip, child: ... InkWell(...))` inside `Semantics(button: true, label: tooltip)`. Because `Tooltip` and `InkWell` already provide the label and button trait, this can produce duplicate announcements (e.g., `"Aproximar mapa, Aproximar mapa"`).
- **Concrete Fix**:
  Remove the outer `Semantics` wrapper on `_MapControlCircleButton` (and use a single consistent label on `Tooltip` for the recenter button) so `Tooltip` + `InkWell` expose one clean button node.

#### L3. `AppErrorView` wraps its interactive retry button inside `liveRegion: true`
- **File**: [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L139-L196)
- **Category**: Semantics & Screen Readers
- **Defect**: `Semantics(container: true, liveRegion: true)` wraps the entire `AppErrorView` card, including the `'Tentar novamente'` `FilledButton.icon`. Live regions should wrap only the status/error announcement text, not interactive controls.
- **Concrete Fix**:
  Move `Semantics(container: true, liveRegion: true)` to wrap only the title and `message` `Text` widgets, leaving the retry button outside the live region.
