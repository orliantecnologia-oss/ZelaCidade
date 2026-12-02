# Accessibility (a11y) Audit Report — `CatalogAndConfigScreen`

- **Target file:** [`catalog_and_config_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart)
- **Directly rendered sub-widgets & theme/test files inspected:**
  - [`admin_page_header.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/core/widgets/admin_page_header.dart)
  - [`app_status_filter_bar.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_status_filter_bar.dart)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart)

---

## Summary of Findings

| Severity | Count |
| --- | --- |
| Critical | 0 |
| High | 3 |
| Medium | 4 |
| Low | 2 |

---

## High Severity Findings

### 1. Misleading screen reader semantics on tab navigation (`AppStatusFilterBar`)
- **Category:** Semantics and screen readers
- **Location:** [`catalog_and_config_screen.dart:112-144`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L112-L144) and [`app_status_filter_bar.dart:177-182`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_status_filter_bar.dart#L177-L182)
- **Defect:** `CatalogAndConfigScreen` uses `AppStatusFilterBar<int>` as a 4-tab navigation switcher (`Categorias e SLAs`, `Setores e Equipes`, `Comunicados e Modo`, `Moderação`). However, `_SegmentTile` in `AppStatusFilterBar` hardcodes occurrence-filter semantics:
  - `'${segment.label}, filtro ativo'` / `'Filtrar por ${segment.label}'`
  - `', ${segment.count} ocorrência(s)'`
  Screen reader users hear *"Categorias e SLAs, filtro ativo, 9 ocorrência(s)"* or *"Setores e Equipes, 12 ocorrência(s)"* instead of tab/section navigation semantics and accurate item counts.
- **Code fix:** Add an optional `semanticLabelBuilder` (or `countUnit` / `isTabBar` mode) to `AppFilterSegment` / `AppStatusFilterBar`, and supply accurate labels in `CatalogAndConfigScreen`:

```dart
// In app_status_filter_bar.dart (AppFilterSegment)
class AppFilterSegment<T> {
  const AppFilterSegment({
    required this.value,
    required this.label,
    this.count,
    this.dotColor,
    this.icon,
    this.semanticLabel,
  });
  ...
  final String? semanticLabel;
}

// In _SegmentTile.build:
final defaultSemantic = segment.count == null
    ? (selected ? '${segment.label}, filtro ativo' : 'Filtrar por ${segment.label}')
    : (selected
        ? '${segment.label}, filtro ativo, ${segment.count} ocorrência(s)'
        : 'Filtrar por ${segment.label}, ${segment.count} ocorrência(s)');
final semanticWithCount = segment.semanticLabel ?? defaultSemantic;

// In catalog_and_config_screen.dart:
AppFilterSegment(
  value: 0,
  label: 'Categorias e SLAs',
  count: categories.length,
  icon: LucideIcons.layers,
  semanticLabel:
      'Aba Categorias e SLAs, ${categories.length} categorias${_activeTab == 0 ? ', selecionada' : ''}',
),
```

### 2. `ChoiceChip` tap targets may fall below 44x44 / 48x48 dp on Web/Desktop
- **Category:** Tap targets
- **Location:** [`catalog_and_config_screen.dart:410-446`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L410-L446) and [`app_theme.dart:244-251`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L244-L251)
- **Defect:** In `_buildAnnouncementsTab`, `ChoiceChip` is rendered without setting `materialTapTargetSize: MaterialTapTargetSize.padded`. Because `zela_admin` targets Web/Desktop where `ThemeData.materialTapTargetSize` defaults to `shrinkWrap`, and `chipTheme` sets `padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)`, the resulting chip height (~32–36 dp) fails the 44x44 dp (WCAG/Web/iOS) and 48x48 dp (Android) minimum tap target guidelines.
- **Code fix:** Explicitly set `materialTapTargetSize: MaterialTapTargetSize.padded` on `ChoiceChip` (or in `chipTheme`):

```dart
ChoiceChip(
  materialTapTargetSize: MaterialTapTargetSize.padded,
  label: Text(mode.shortBadge),
  selected: muni.institutionalMode == mode,
  onSelected: (_) async { ... },
)
```

### 3. `FocusManager.instance.primaryFocus?.unfocus()` destroys keyboard focus flow
- **Category:** Focus and keyboard navigation
- **Location:** [`catalog_and_config_screen.dart:37`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L37) and [`catalog_and_config_screen.dart:415`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L415)
- **Defect:**
  - In `_publishAnnouncement()` (line 37), `unfocus()` is called unconditionally before validation. If validation fails, keyboard focus is dropped from the form instead of moving to the first invalid field.
  - In `ChoiceChip.onSelected` (line 415), `unfocus()` clears focus before opening the confirmation `AlertDialog`, so dismissing or confirming the dialog leaves keyboard/switch users without an active focus target.
- **Code fix:** Remove `unfocus()` from `ChoiceChip.onSelected`, add `FocusNode`s for `_annTitleCtrl` and `_annBodyCtrl`, and focus the first invalid field on validation failure:

```dart
final _annTitleFocus = FocusNode();
final _annBodyFocus = FocusNode();

@override
void dispose() {
  _annTitleCtrl.dispose();
  _annBodyCtrl.dispose();
  _annTitleFocus.dispose();
  _annBodyFocus.dispose();
  super.dispose();
}

// Inside _publishAnnouncement():
if (nextTitleErr != null || nextBodyErr != null) {
  await HapticFeedback.heavyImpact();
  setState(() {
    _annTitleError = nextTitleErr;
    _annBodyError = nextBodyErr;
  });
  if (nextTitleErr != null) {
    _annTitleFocus.requestFocus();
  } else {
    _annBodyFocus.requestFocus();
  }
  return;
}
```

---

## Medium Severity Findings

### 4. Section headings lack `Semantics(header: true)`
- **Category:** Semantics and screen readers
- **Location:** [`catalog_and_config_screen.dart:280-283`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L280-L283), [`346-349`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L346-L349), [`388-391`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L388-L391), [`460-463`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L460-L463), [`566-569`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L566-L569)
- **Defect:** Unlike `AdminPageHeader`, none of the five section headings inside the tab views (`Setores e Secretarias`, `Equipes Operacionais em Campo`, `Regime Institucional do Município`, `Publicar novo comunicado ao cidadão`, `Moderação e Segurança da Informação`) are wrapped in `Semantics(header: true)`, preventing screen reader heading navigation.
- **Code fix:** Wrap each section heading in `Semantics(header: true, child: Text(...))`.

### 5. Announcement form validation errors lack a `liveRegion` announcement
- **Category:** Semantics and screen readers
- **Location:** [`catalog_and_config_screen.dart:44-51`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L44-L51) and [`465-540`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L465-L540)
- **Defect:** When `_publishAnnouncement()` fails validation, `_annTitleError` and `_annBodyError` are updated via `setState`, but there is no `Semantics(container: true, liveRegion: true, ...)` error summary to alert screen reader users immediately when they press "Publicar comunicado".
- **Code fix:** Render a conditional live-region error summary above the submit button (or top of form) whenever `_annTitleError != null || _annBodyError != null`:

```dart
if (_annTitleError != null || _annBodyError != null)
  Semantics(
    container: true,
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        'Corrija os campos obrigatórios antes de publicar.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.tokens.danger,
              fontWeight: FontWeight.w600,
            ),
      ),
    ),
  ),
```

### 6. `Row` layouts with trailing `PriorityBadge` or `Chip` can squeeze text at large text scales
- **Category:** Text scaling
- **Location:** [`catalog_and_config_screen.dart:182-214`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L182-L214) and [`291-312`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L291-L312)
- **Defect:** Both `_buildCategoriesTab` (line 182) and `_buildTeamsTab` (line 291) place an `Expanded(child: Column(...))` beside an un-flexed trailing badge/chip (`PriorityBadge` or `Chip(label: Text('Triagem ...'))`) inside a `Row`. At high system text scale factors (e.g. `2.0x`) on narrow screens, the trailing widget expands while the `Expanded` text column is squeezed into a very narrow strip, causing awkward wrapping or clipping.
- **Code fix:** Stack the badge/chip below the title block when `MediaQuery.textScalerOf(context).scale(14) / 14 >= 1.4` or when available width is narrow, or wrap `PriorityBadge` / `Chip` in `Flexible` / `Wrap`.

### 7. Automated accessibility tests miss Tabs 1–3, Dark/Mobile tap targets, and 2.0x text scaling
- **Category:** Automated accessibility testing
- **Location:** [`widget_test.dart:62`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L62) and [`84-114`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L84-L114)
- **Defect:** `widget_test.dart` tests `CatalogAndConfigScreen` only on Tab 0 (`Categorias e SLAs`), only runs `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` on Desktop Light (`1280x820`), and only tests text scaling up to `1.3x` (below WCAG's `2.0x` benchmark). Consequently, interactive controls on Tabs 1–3 (such as `ChoiceChip` on Tab 2 and moderation buttons on Tab 3) are not verified by `meetsGuideline(...)`.
- **Code fix:** Add a dedicated widget test for `CatalogAndConfigScreen` that taps through all 4 tabs and runs `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline` in both Light and Dark themes, plus a `TextScaler.linear(2.0)` overflow check.

---

## Low Severity Findings

### 8. Decorative icons in category and team cards are not explicitly excluded from semantics
- **Category:** Semantics and screen readers
- **Location:** [`catalog_and_config_screen.dart:184-192`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L184-L192) and [`355-367`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L355-L367)
- **Defect:** `Icon(cat.iconData)` and `Icon(LucideIcons.users)` omit `semanticLabel` (so Flutter ignores them), but wrapping the decorative icon containers in `ExcludeSemantics` makes the decorative intent explicit and resilient to future changes.
- **Code fix:** Wrap the icon `Container`s in `ExcludeSemantics(child: Container(...))`.

### 9. Danger `FilledButton` overrides `backgroundColor` without explicitly pairing `foregroundColor`
- **Category:** Visual and color contrast
- **Location:** [`catalog_and_config_screen.dart:612-615`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L612-L615) and [`632-635`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/catalog/presentation/catalog_and_config_screen.dart#L632-L635)
- **Defect:** `FilledButton.styleFrom(backgroundColor: tokens.danger)` relies implicitly on `FilledButtonThemeData`'s `foregroundColor` (`onPrimary`). While current contrast passes in both Light (`#FFFFFF` on `#B91C1C`) and Dark (`#0B0F17` on `#F87171`) themes, any future change to `onPrimary` could break contrast on danger buttons.
- **Code fix:** Explicitly set `foregroundColor: Theme.of(context).colorScheme.onError` (or `Theme.of(context).colorScheme.onPrimary`) alongside `backgroundColor: tokens.danger`.
