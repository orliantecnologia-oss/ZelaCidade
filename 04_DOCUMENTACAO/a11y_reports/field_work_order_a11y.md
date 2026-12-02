# Accessibility (a11y) Audit Report — `WorkOrderDetailScreen` & Core ZelaCidade Widgets

**Target Scope:**
- Page: [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart)
- Directly rendered core widgets (`packages/zela_core/lib/src/widgets/`):
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart)
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart)
  - [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart)
- Theme, scaling, and automated tests:
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
  - [`formatters.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/utils/formatters.dart) & [`main.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/main.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart) & [`field_wo_detail_light.png`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/goldens/field_wo_detail_light.png)

---

## Executive Summary & 6-Category Coverage Matrix

| Severity | Count |
|:---|---:|
| **Critical** | 3 |
| **High** | 7 |
| **Medium** | 5 |
| **Low** | 3 |
| **Total** | **18** |

| Audit Category | Status | Key Gaps Identified |
|:---|:---|:---|
| **1. Semantics & Screen Readers** | Needs Fixes | Real images in `AppAttachmentPreview` drop `semanticLabel`; body section headers lack `header: true`; badges/chips lack context prefixes; impediment dialog omits success confirmation; map preview uses misleading `"Local selecionado no mapa"` label. |
| **2. Tap Targets** | Partial Pass | Primary buttons (`48x48` / `48x50` minSize) and `CheckboxListTile` pass Android/iOS targets, but `ZelaMapCanvas` attaches a non-null `GestureDetector.onTap` on markers even when `onSelectOccurrence == null`. |
| **3. Visual & Color Contrast** | Needs Fixes | `TextField` boundaries in `AppCard` fail WCAG 1.4.11 (`1.23:1` Light, `1.44:1` Dark); Dark-mode `selectedPin` icon fails 3:1 (`2.54:1`); `inversePrimary` on `inverseSurface` fails (`3.45:1` Light, `1.72:1` Dark); `OutlinedButton` borders are faint (`1.36:1` Light, `1.85:1` Dark). |
| **4. Text Scaling** | Needs Fixes | `applySafeTextScaler` caps scale at `1.35x` (blocks WCAG 1.4.4 `2.0x`); `ZelaMapCanvas` overlay pill lacks right-edge constraint and clips; top OS/protocol row and `_TonalBadge` use `maxLines: 1` + ellipsis; `AppEmptyState`/`AppErrorView` lack scroll containers; side-by-side photo buttons squeeze at `1.3x+`. |
| **5. Focus & Keyboard Navigation** | Needs Fixes | `AppPressable` and `ZelaMapCanvas` markers use raw `GestureDetector` with zero `Tab`/Switch-Access focus or `Enter`/`Space` activation; `_reportImpediment` destroys `primaryFocus` before opening dialog without restoring on cancel. |
| **6. Automated Accessibility Testing** | Incomplete | Existing `flutter test test/widget_test.dart` passes (`+1`) ONLY above the fold in Light Mode at `1.0x`; missing `iOSTapTargetGuideline`, Dark Mode, scrolled bottom controls, scaled-text guideline checks (`1.3x`/`2.0x`), loading/error/empty states, and impediment dialog tests. |

---

## Findings by Severity

---

## Critical

### C1. `AppAttachmentPreview` drops `semanticLabel` for photo attachments (`Image.memory` & `CachedNetworkImage`)
- **Category:** Semantics and screen readers (WCAG 1.1.1 Non-text Content)
- **File:** [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart#L40-L62)
- **Lines:** 40–62
- **Defect:** When a citizen photo or operational evidence photo has in-memory bytes (`Image.memory`, lines 43–47) or a remote URL (`CachedNetworkImage`, lines 52–58), `attachment.label` is completely omitted. Screen readers either ignore the photo or announce an unlabeled graphic, making field operators unable to distinguish citizen photos from "Foto Antes" / "Foto Depois" evidence.
- **Concrete Code Fix:**
  ```dart
  String _semanticDescription() {
    final stageLabel = switch (attachment.stage) {
      'before' => 'Foto antes do serviço',
      'after' => 'Foto depois do serviço',
      'during' => 'Foto durante o serviço',
      'impediment' => 'Foto de impedimento',
      _ => 'Fotografia do cidadão',
    };
    return '$stageLabel: ${attachment.label}';
  }

  Widget _buildContent(BuildContext context, AppBrandTokens tokens) {
    final description = _semanticDescription();
    final bytes = attachment.bytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        semanticLabel: description,
        errorBuilder: (_, _, _) => _fallbackTile(context, tokens),
      );
    }

    final url = attachment.networkUrl;
    if (url != null && url.startsWith('http')) {
      return Semantics(
        image: true,
        label: description,
        child: ExcludeSemantics(
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            fadeInDuration: const Duration(milliseconds: 240),
            placeholder: (_, _) => Container(color: tokens.surfaceMuted),
            errorWidget: (_, _, _) => _fallbackTile(context, tokens),
          ),
        ),
      );
    }

    return _seededEvidenceCard(context, tokens);
  }
  ```

---

### C2. `AppPressable` and `ZelaMapCanvas` interactive markers are completely unreachable via keyboard and Switch Access
- **Category:** Focus and keyboard navigation (WCAG 2.1.1 Keyboard, 2.4.7 Focus Visible)
- **Files:**
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L39-L74) (lines 39–74)
  - [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L195-L223) (lines 195–223)
- **Defect:** Both `AppPressable` and `_buildOccurrenceMarker` wrap a `GestureDetector` inside `Semantics(button: true)` without any `Focus`, `FocusableActionDetector`, `InkWell`, or `ActivateIntent` keyboard action, and draw no visual focus indicator. Hardware keyboard and Switch Access users cannot `Tab` to these controls, see focus state, or activate them with `Enter`/`Space`.
- **Concrete Code Fix (`app_pressable.dart`):**
  ```dart
  class _AppPressableState extends State<AppPressable> {
    bool _pressed = false;
    bool _focused = false;

    void _setPressed(bool value) {
      if (!widget.enabled || widget.onTap == null) return;
      if (_pressed != value) setState(() => _pressed = value);
    }

    void _activate() {
      if (!widget.enabled || widget.onTap == null) return;
      if (widget.haptic) HapticFeedback.lightImpact();
      widget.onTap?.call();
    }

    @override
    Widget build(BuildContext context) {
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      final isInteractive = widget.enabled && widget.onTap != null;
      final focusColor = Theme.of(context).colorScheme.primary;

      return Semantics(
        button: true,
        enabled: isInteractive,
        label: widget.semanticLabel,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minSize,
            minHeight: widget.minSize,
          ),
          child: FocusableActionDetector(
            enabled: isInteractive,
            onShowFocusHighlight: (focused) {
              if (_focused != focused) setState(() => _focused = focused);
            },
            actions: <Type, Action<Intent>>{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  _activate();
                  return null;
                },
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _setPressed(true),
              onTapUp: (_) => _setPressed(false),
              onTapCancel: () => _setPressed(false),
              onTap: isInteractive ? _activate : null,
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                decoration: _focused
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(widget.borderRadius),
                        border: Border.all(color: focusColor, width: 2),
                      )
                    : null,
                child: AnimatedScale(
                  scale: (_pressed && !reduceMotion) ? 0.97 : 1.0,
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 140),
                  curve: Curves.easeOutCubic,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      );
    }
  }
  ```

---

### C3. Global `applySafeTextScaler` blocks system text scaling above `1.35x`, violating WCAG 1.4.4 (`200%`)
- **Category:** Text scaling (WCAG 1.4.4 Resize Text)
- **Files:**
  - [`formatters.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/utils/formatters.dart#L137-L146) (lines 137–146)
  - [`main.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/main.dart#L49-L55) (lines 49–55)
- **Defect:** `applySafeTextScaler` clamps `MediaQuery.textScalerOf(context)` with `maxScaleFactor: 1.35`. Android 14+ supports up to `2.0x` (200%) system font scaling and WCAG 1.4.4 requires text resizing up to 200% without loss of content or functionality. Silencing user settings above 135% prevents low-vision field staff from reading the interface at their chosen OS scale.
- **Concrete Code Fix (`formatters.dart`):**
  ```dart
  /// Respeita a escala de texto do sistema até pelo menos 200% (WCAG 1.4.4).
  Widget applySafeTextScaler(BuildContext context, Widget? child) {
    final clamped = MediaQuery.textScalerOf(context).clamp(
      minScaleFactor: 0.90,
      maxScaleFactor: 2.0,
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: clamped),
      child: child ?? const SizedBox.shrink(),
    );
  }
  ```
  *(Note: Pair this fix with Findings H1, H2, H6, and M4 so the layout stays overflow-free up to `2.0x`.)*

---

## High

### H1. `ZelaMapCanvas` coordinate-mode badge lacks right-edge constraint and wraps onto zero lines, clipping text
- **Category:** Text scaling
- **Files:**
  - [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L135-L167) (lines 135–167)
  - Visual evidence: [`field_wo_detail_light.png`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/goldens/field_wo_detail_light.png)
- **Defect:** `Positioned(left: 10, bottom: 10)` provides no `right` bound, and `Row` renders an unconstrained `Text(...)` inside `ClipRRect`. As visible in `field_wo_detail_light.png`, even at `1.0x` the `"Coordenada operacional precisa"` pill nearly touches the right map edge; at `1.3x`–`2.0x` (or when displaying the longer `'Localização aproximada (Privacidade ativa)'`), the text extends past the map bounds and is silently clipped by `ClipRRect`.
- **Concrete Code Fix (`zela_map.dart` lines 135–167):**
  ```dart
  Positioned(
    left: 10,
    right: 10,
    bottom: 10,
    child: Align(
      alignment: Alignment.bottomLeft,
      child: MergeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: tokens.surfaceElevated.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                usePublicCoordinates
                    ? LucideIcons.shieldCheck
                    : LucideIcons.mapPin,
                size: 13,
                color: primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  usePublicCoordinates
                      ? 'Localização aproximada (Privacidade ativa)'
                      : 'Coordenada operacional precisa',
                  softWrap: true,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: tokens.textPrimary,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
  ```

---

### H2. Single-line truncation and horizontal overflow risk in OS header `Row` and `_TonalBadge`
- **Category:** Text scaling
- **Files:**
  - [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L220-L236) (lines 220–236)
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart#L147-L158) (lines 147–158)
- **Defect:** In `WorkOrderDetailScreen`, `'${wo.osNumber} • ${wo.occurrenceProtocol}'` is forced into `maxLines: 1, overflow: TextOverflow.ellipsis` inside `Row` next to an unconstrained `WorkOrderStatusBadge`. Inside `_TonalBadge`, the label is also locked to `maxLines: 1, overflow: TextOverflow.ellipsis`. When `textScale` increases (`1.3x`–`2.0x`) on narrow viewports (`320–360dp`) or with longer statuses like `'Aguardando atribuição'` / `'Concluída pela equipe'`, the protocol string truncates into `"..."` or the badge overflows horizontally.
- **Concrete Code Fix (`work_order_detail_screen.dart` lines 220–236):**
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
  **Concrete Code Fix (`app_badges.dart` lines 147–158):**
  ```dart
  Flexible(
    child: Text(
      label,
      softWrap: true,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
    ),
  ),
  ```

---

### H3. `TextField` borders inside `AppCard` fail WCAG 1.4.11 Non-Text Contrast (3:1) in Light and Dark modes
- **Category:** Visual and color contrast (WCAG 1.4.11 Non-text Contrast)
- **Files:**
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L130-L159) (lines 130–159)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart#L11-L28) (lines 11, 28)
  - Rendered at [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L383-L401) (lines 98–106, 383–401)
- **Defect:** `AppTheme.inputDecorationTheme` sets `fillColor: tokens.surfaceElevated` (`#FFFFFF` Light / `#131A2A` Dark), which is identical to `AppCard`'s `surfaceElevated` background (`1.00:1`). Thus, the only boundary distinguishing the editable `TextField` hit/input region is `enabledBorder: BorderSide(color: tokens.borderSubtle, width: 1.2)`:
  - **Light mode:** `#E2E8F0` on `#FFFFFF` = **1.23:1** (requires >= 3.0:1).
  - **Dark mode:** `0x1FFFFFFF` (`rgb(48, 54, 68)` composited on `#131A2A`) = **1.44:1** (requires >= 3.0:1).
- **Concrete Code Fix (`app_theme.dart` lines 130–159):**
  Using `const Color(0xFF64748B)` (`4.76:1` on `#FFFFFF` Light surface; `3.07:1` on `#1E293B` Dark muted surface and `3.65:1` on `#131A2A` Dark elevated surface) and `fillColor: isDark ? tokens.surfaceMuted : tokens.surfaceElevated` gives 3:1+ border contrast in both themes while keeping placeholder/label contrast >= 4.5:1:
  ```dart
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: isDark ? tokens.surfaceMuted : tokens.surfaceElevated,
    hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textMuted),
    labelStyle: textTheme.bodyMedium?.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w500,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: const BorderSide(color: Color(0xFF64748B), width: 1.4),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: const BorderSide(color: Color(0xFF64748B), width: 1.4),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: BorderSide(color: primary, width: 2.0),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: BorderSide(color: tokens.danger, width: 1.5),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: BorderSide(color: tokens.danger, width: 2.0),
    ),
  ),
  ```

---

### H4. `ZelaMapCanvas` `selectedPin` icon/border fails 3:1 non-text contrast in Dark Mode (`2.54:1`)
- **Category:** Visual and color contrast (WCAG 1.4.11 Non-text Contrast)
- **File:** [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L111-L127)
- **Lines:** 111–127
- **Defect:** The selected pin renders `Colors.white` (`#FFFFFF`) for the `LucideIcons.mapPin` icon and circular border over `color: primary`. In Dark Mode, `primary` is `AppColors.darkPrimary` (`#60A5FA`), producing a contrast ratio of **2.54:1** (fails WCAG 1.4.11 3:1 minimum).
- **Concrete Code Fix (`zela_map.dart` lines 111–127):**
  ```dart
  final onPrimary = Theme.of(context).colorScheme.onPrimary;
  ...
  Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: primary,
      shape: BoxShape.circle,
      border: Border.all(
        color: onPrimary,
        width: 2.5,
      ),
    ),
    child: Icon(
      LucideIcons.mapPin,
      size: 18,
      color: onPrimary,
    ),
  ),
  ```
  *(Yields **8.72:1** in Light mode and **7.54:1** in Dark mode.)*

---

### H5. `AppTheme` `inversePrimary` against `inverseSurface` fails WCAG 1.4.3 text contrast (`3.45:1` Light / `1.72:1` Dark)
- **Category:** Visual and color contrast (WCAG 1.4.3 Contrast Minimum)
- **File:** [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L62-L64)
- **Lines:** 62–64
- **Defect:** `AppTheme` maps `inverseSurface: tokens.textPrimary` (`#0F172A` Light / `#F8FAFC` Dark) and `inversePrimary: tokens.primaryInteractive` (`#2563EB` Light / `#93C5FD` Dark). Material 3 `SnackBarAction` defaults to `colorScheme.inversePrimary` on `colorScheme.inverseSurface`:
  - **Light mode:** `#2563EB` on `#0F172A` = **3.45:1** (fails 4.5:1).
  - **Dark mode:** `#93C5FD` on `#F8FAFC` = **1.72:1** (severely fails 4.5:1).
- **Concrete Code Fix (`app_theme.dart` lines 62–65 & adding `snackBarTheme`):**
  ```dart
  inverseSurface: tokens.textPrimary,
  onInverseSurface: tokens.canvas,
  inversePrimary: isDark ? AppColors.lightPrimary : AppColors.darkPrimary,
  ```
  *(Check: Light `#60A5FA` on `#0F172A` = **7.02:1**; Dark `#1E40AF` on `#F8FAFC` = **8.34:1**!)*
  And add explicit `snackBarTheme`:
  ```dart
  snackBarTheme: SnackBarThemeData(
    backgroundColor: tokens.textPrimary,
    contentTextStyle: textTheme.bodyMedium?.copyWith(color: tokens.canvas),
    actionTextColor: isDark ? AppColors.lightPrimary : AppColors.darkPrimary,
  ),
  ```

---

### H6. `AppEmptyState` and `AppErrorView` lack scrollable containers and overflow at high text scale or landscape
- **Category:** Text scaling
- **File:** [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L81-L141)
- **Lines:** 81–141 (`AppEmptyState`) and 212–261 (`AppErrorView`)
- **Defect:** Both `AppEmptyState` and `AppErrorView` place a fixed-column layout directly inside `Center(...)` with no `SingleChildScrollView`. When `WorkOrderDetailScreen` enters its empty (`wo == null`) or error state on a shorter viewport, landscape orientation, or at `1.5x`–`2.0x` text scale, `Column` overflows vertically and clips/throws `RenderFlex overflowed`.
- **Concrete Code Fix (`app_state_views.dart`):**
  Wrap both `AppEmptyState` and `AppErrorView` bodies with `LayoutBuilder` + `SingleChildScrollView`:
  ```dart
  return LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - 64).clamp(0, double.infinity),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ... existing children ...
              ],
            ),
          ),
        ),
      ),
    ),
  );
  ```

---

### H7. Automated accessibility test suite misses iOS targets, Dark Mode, scaled text, scrolled content, and secondary states
- **Category:** Automated accessibility testing
- **File:** [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart#L47-L85)
- **Lines:** 47–85
- **Defect:** While running `flutter test test/widget_test.dart` passes (`+1`) for the current assertions, the test suite has major blind spots for `WorkOrderDetailScreen`:
  1. `iOSTapTargetGuideline` is never checked.
  2. `AppTheme.dark` is never checked with `meetsGuideline(...)`, allowing Dark Mode contrast regressions (H3, H4, H5) to pass unnoticed.
  3. Under `textScale: 1.3` (lines 72–80), `meetsGuideline(...)` is omitted, and `2.0` (WCAG 1.4.4) is never tested.
  4. `WorkOrderDetailScreen` is never scrolled before running `meetsGuideline(...)` — everything below `ZelaMapCanvas` (checklist, photo buttons, `TextField`s, all 5 `'Ações da equipe'` buttons) goes unaudited at runtime.
  5. `AppEmptyState` (`workOrderId: 'missing'`), `AppErrorView`, `AppSkeletonList`, `AppAttachmentPreview`, and the `_reportImpediment` `AlertDialog` are never tested against `meetsGuideline(...)`.
- **Concrete Code Fix (`widget_test.dart`):**
  ```dart
  Future<void> _expectA11yGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  }

  testWidgets('WorkOrderDetailScreen full A11y audit (Light, Dark, 2.0x, scrolled & dialog)',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final handle = tester.ensureSemantics();
    try {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          await tester.pumpWidget(
            _buildFieldHarness(
              screen: const WorkOrderDetailScreen(workOrderId: 'wo-1'),
              theme: theme,
              textScale: scale,
            ),
          );
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          await _expectA11yGuidelines(tester);

          // Scroll to audit checklist, TextFields, and bottom action buttons
          await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -600));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await _expectA11yGuidelines(tester);
        }
      }

      // Audit Impediment Dialog
      await tester.tap(find.text('Informar impedimento'));
      await tester.pumpAndSettle();
      await _expectA11yGuidelines(tester);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Audit Empty State
      await tester.pumpWidget(
        _buildFieldHarness(
          screen: const WorkOrderDetailScreen(workOrderId: 'non-existent'),
          theme: AppTheme.light,
          textScale: 2.0,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await _expectA11yGuidelines(tester);
    } finally {
      handle.dispose();
    }
  });
  ```

---

## Medium

### M1. Missing `Semantics(header: true)` on body section headings and state-view titles
- **Category:** Semantics and screen readers (WCAG 1.3.1 Info and Relationships)
- **Files:**
  - [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L238-L409) (lines 238, 297, 307, 339, 378, 406)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L117-L240) (lines 117, 236)
- **Defect:** While `AppBar` sets header semantics on its title, none of the 6 content headings on `WorkOrderDetailScreen` (`wo.title`, `'Fotografias do cidadão'`, `'Checklist de execução'`, `'Evidências operacionais'`, `'Registro de execução e materiais'`, `'Ações da equipe'`) nor the titles in `AppEmptyState` / `AppErrorView` carry `Semantics(header: true)`. Screen-reader users cannot jump section-by-section using heading navigation.
- **Concrete Code Fix:**
  Wrap section headings with `Semantics(header: true, child: Text(...))`:
  ```dart
  Semantics(
    header: true,
    child: Text(
      'Checklist de execução',
      style: Theme.of(context).textTheme.titleMedium,
    ),
  ),
  ```
  Apply identically to `wo.title` (line 238), `'Fotografias do cidadão'` (line 297), `'Evidências operacionais (${wo.evidences.length})'` (line 339), `'Registro de execução e materiais'` (line 378), `'Ações da equipe'` (line 406), `AppEmptyState` `title` (`app_state_views.dart` line 117), and `AppErrorView` `'Não foi possível carregar'` (`app_state_views.dart` line 236).

---

### M2. Badges, neighborhood chip, and attachment fallbacks lack descriptive semantic labels
- **Category:** Semantics and screen readers (WCAG 1.3.1, 4.1.2)
- **Files:**
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart#L45-L163) (lines 45–163)
  - [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L252-L259) (lines 252–259)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart#L64-L109) (lines 64–109)
- **Defect:**
  1. `WorkOrderStatusBadge` and `PriorityBadge` announce bare strings (`"Em execução"`, `"Alta"`) without category context (`"Status da OS: ..."` / `"Prioridade: ..."`).
  2. Neighborhood `Chip` (line 253) announces only the neighborhood name (`"Centro"`) without `"Bairro: "`.
  3. `AppAttachmentPreview._seededEvidenceCard` relies on icon/color (`circleCheck` + green vs `camera` + blue) without unified `Semantics(image: true, ...)` and stage context; `_fallbackTile` announces `"Imagem indisponível"` without `attachment.label`.
- **Concrete Code Fix (`app_badges.dart`):**
  ```dart
  class _TonalBadge extends StatelessWidget {
    const _TonalBadge({
      required this.icon,
      required this.label,
      required this.semanticPrefix,
      required this.foreground,
      required this.background,
      required this.compact,
    });

    final IconData icon;
    final String label;
    final String semanticPrefix;
    // ...

    @override
    Widget build(BuildContext context) {
      return Semantics(
        label: '$semanticPrefix: $label',
        child: ExcludeSemantics(
          child: Container(
            // existing decoration & Row ...
          ),
        ),
      );
    }
  }
  ```
  Pass `semanticPrefix: 'Prioridade'` in `PriorityBadge` and `'Status da ordem de serviço'` in `WorkOrderStatusBadge`.
  **Concrete Code Fix (`work_order_detail_screen.dart` lines 253–259):**
  ```dart
  Semantics(
    label: 'Bairro: ${wo.neighborhoodName}',
    child: ExcludeSemantics(
      child: Chip(
        avatar: const Icon(LucideIcons.mapPin, size: 14),
        label: Text(wo.neighborhoodName),
      ),
    ),
  ),
  ```
  **Concrete Code Fix (`app_image.dart` lines 64–109):**
  Wrap `_seededEvidenceCard` with `Semantics(image: true, label: _semanticDescription(), child: ExcludeSemantics(...))` and update `_fallbackTile` with `MergeSemantics` and `'${_semanticDescription()} — Imagem indisponível'`.

---

### M3. `_reportImpediment` dialog loses focus restoration, lacks inline validation, omits `scrollable: true`, and gives no success announcement
- **Category:** Focus and keyboard navigation / Semantics & Live Announcements (WCAG 2.4.3, 3.3.1, 4.1.3)
- **File:** [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L91-L139)
- **Lines:** 91–139
- **Defect:**
  1. Line 92 calls `FocusManager.instance.primaryFocus?.unfocus()` before `showDialog`, discarding the triggering button's focus so canceling the dialog leaves keyboard focus stranded at the top of the tree.
  2. Pressing `"Registrar impedimento"` with empty text pops `true` immediately, closes the dialog, loses context, and only afterward shows a `SnackBar` failure.
  3. `AlertDialog` omits `scrollable: true`, risking vertical overflow when the IME keyboard is open at `1.35x`–`2.0x` font scale.
  4. On `AppSuccess<void>` (lines 136–138), no `SnackBar` confirmation is shown (unlike `_captureEvidence` and `_advanceStatus`), leaving screen-reader users without confirmation that the OS became `Impedida`.
- **Concrete Code Fix (`work_order_detail_screen.dart` lines 91–139):**
  ```dart
  Future<void> _reportImpediment(WorkOrder wo) async {
    final previousFocus = FocusManager.instance.primaryFocus;
    final reasonCtrl = TextEditingController();
    String? errorText;

    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          title: const Text('Informar impedimento operacional'),
          content: TextField(
            controller: reasonCtrl,
            autofocus: true,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Motivo do impedimento',
              hintText: 'Ex.: Chuva intensa / Veículo estacionado sobre o bueiro',
              errorText: errorText,
            ),
            onChanged: (_) {
              if (errorText != null) setDialogState(() => errorText = null);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = reasonCtrl.text.trim();
                if (trimmed.isEmpty) {
                  setDialogState(
                    () => errorText = 'Descreva o motivo do impedimento.',
                  );
                  return;
                }
                Navigator.of(ctx).pop(trimmed);
              },
              child: const Text('Registrar impedimento'),
            ),
          ],
        ),
      ),
    );
    reasonCtrl.dispose();

    if (reason == null) {
      previousFocus?.requestFocus();
      return;
    }
    if (!mounted) return;

    final res = await ref.read(zelaRepositoryProvider).updateWorkOrderStatus(
          workOrderId: wo.id,
          newStatus: WorkOrderStatus.impeded,
          impedimentReason: reason,
        );
    if (!mounted) return;
    if (res is AppError<void>) {
      await HapticFeedback.heavyImpact();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.failure.message)),
      );
      return;
    }
    await HapticFeedback.mediumImpact();
    ref.read(dataRevisionProvider.notifier).bump();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impedimento registrado na Ordem de Serviço.')),
    );
  }
  ```

---

### M4. Side-by-side photo buttons and fixed `AspectRatio` evidence caption degrade at large font scales
- **Category:** Text scaling
- **Files:**
  - [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L344-L365) (lines 344–365)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart#L25-L93) (lines 25–93)
- **Defect:**
  1. `'Foto Antes'` and `'Foto Depois'` share a fixed 2-column `Row` (`Expanded`), giving each button under `160dp` width on `360dp` screens; at `1.35x`–`2.0x` font scale, labels wrap tightly or become cramped.
  2. `_seededEvidenceCard` places scalable `Text` (`maxLines: 2, overflow: TextOverflow.ellipsis`) inside a fixed `AspectRatio(16/10)` container, truncating labels or risking vertical overflow on small viewports at `2.0x`.
- **Concrete Code Fix (`work_order_detail_screen.dart` lines 344–365):**
  ```dart
  LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1.0);
      final stackButtons = constraints.maxWidth < 360 || scale >= 1.3;
      final beforeBtn = OutlinedButton.icon(
        onPressed: () => _captureEvidence(wo, 'before'),
        icon: const Icon(LucideIcons.camera, size: 16),
        label: const Text('Foto Antes'),
      );
      final afterBtn = OutlinedButton.icon(
        onPressed: () => _captureEvidence(wo, 'after'),
        icon: const Icon(LucideIcons.circleCheck, size: 16),
        label: const Text('Foto Depois'),
      );
      if (stackButtons) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            beforeBtn,
            const SizedBox(height: 10),
            afterBtn,
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: beforeBtn),
          const SizedBox(width: 10),
          Expanded(child: afterBtn),
        ],
      );
    },
  ),
  ```
  And in `app_image.dart`, render `attachment.label` inside a flexible footer below the `AspectRatio` media frame (or allow scrolling/unbounded height for seeded text cards) rather than clipping to `maxLines: 2` inside `AspectRatio`.

---

### M5. `ZelaMapCanvas` static map semantics inaccuracy and unconditional marker `onTap` handler
- **Category:** Semantics and screen readers / Tap targets
- **File:** [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L75-L134)
- **Lines:** 75–134, 199–222
- **Defect:**
  1. When `interactive: false` (as on `WorkOrderDetailScreen` line 292), `selectedPin` still announces `"Local selecionado no mapa"` instead of the actual location context, and `FlutterMap` exposes raw non-interactive tile/canvas structure instead of a concise map preview description.
  2. `_buildOccurrenceMarker` (line 204) always passes `onTap: () => onSelectOccurrence?.call(occ)` even when `onSelectOccurrence == null`, registering an inactive tap action in gesture/semantics trees.
- **Concrete Code Fix (`zela_map.dart`):**
  - Add an optional `String? locationSemanticLabel` parameter to `ZelaMapCanvas` (e.g., passed from `WorkOrderDetailScreen` as `'Mapa da localização: ${wo.normalizedAddress}'`). When `!interactive`, wrap `FlutterMap` in `ExcludeSemantics` and expose `Semantics(image: true, label: locationSemanticLabel ?? 'Mapa da localização', child: ...)` at the container level.
  - In `_buildOccurrenceMarker` (lines 199–222), only bind `InkWell` / `FocusableActionDetector` and `onTap` when `onSelectOccurrence != null`:
    ```dart
    onTap: onSelectOccurrence != null ? () => onSelectOccurrence!(occ) : null,
    ```

---

## Low

### L1. State views lack decorative `ExcludeSemantics` and `liveRegion` loading/error announcements
- **Category:** Semantics and screen readers
- **File:** [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L19-L261)
- **Lines:** 19–55 (`AppSkeletonList`), 89–115 (`AppEmptyState`), 222–234 (`AppErrorView`)
- **Defect:**
  - `AppSkeletonList` wraps the shimmer in `ExcludeSemantics` without announcing `"Carregando..."` to screen readers.
  - `AppEmptyState` and `AppErrorView` do not wrap their purely decorative circular icons in `ExcludeSemantics`, and `AppErrorView` does not set `Semantics(container: true, liveRegion: true)` so async fetch failures are automatically announced.
- **Concrete Code Fix (`app_state_views.dart`):**
  ```dart
  // AppSkeletonList:
  return Semantics(
    container: true,
    liveRegion: true,
    label: 'Carregando conteúdo',
    child: ExcludeSemantics(child: Skeletonizer(/* ... */)),
  );

  // AppEmptyState / AppErrorView decorative icon container:
  ExcludeSemantics(child: SizedBox(width: 132, height: 132, /* ... */));

  // AppErrorView root card:
  Semantics(
    container: true,
    liveRegion: true,
    child: AppCard(/* ... */),
  );
  ```

---

### L2. Faint `OutlinedButton` borders, implicit `FilledButton` foreground coupling, and missing active-status button semantics
- **Category:** Visual and color contrast / Semantics
- **Files:**
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L172-L183) (line 177)
  - [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L411-L460) (lines 411–460)
- **Defect:**
  1. `OutlinedButtonThemeData` border uses `tokens.civicBorder` (`#BFDBFE` on `#F8FAFC` = **1.36:1** Light; `#1E3A8A` on `#0B0F17` = **1.85:1** Dark). While button labels pass 4.5:1 (`8.34:1` Light, `7.54:1` Dark), stronger border contrast improves outdoor legibility for field crews.
  2. `'Enviar para validação'` (`work_order_detail_screen.dart` lines 446–459) overrides `backgroundColor: tokens.success` without explicitly setting `foregroundColor: Theme.of(context).colorScheme.onSecondary`, accidentally relying on `FilledButtonThemeData.foregroundColor` (`onPrimary`).
  3. All 5 action buttons in `'Ações da equipe'` remain active even when `wo.status` already matches the target state, providing no disabled/current-state cue.
- **Concrete Code Fix:**
  - In `app_theme.dart` line 177: use `side: BorderSide(color: primary.withValues(alpha: 0.45), width: 1.3)` (or `const Color(0xFF64748B)` / stronger `civicBorder`).
  - In `work_order_detail_screen.dart` lines 446–459:
    ```dart
    FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: tokens.success,
        foregroundColor: Theme.of(context).colorScheme.onSecondary,
      ),
      onPressed: wo.status == WorkOrderStatus.awaitingValidation
          ? null
          : () => _advanceStatus(wo, WorkOrderStatus.awaitingValidation),
      icon: const Icon(LucideIcons.shieldCheck, size: 16),
      label: Text(
        wo.status == WorkOrderStatus.awaitingValidation
            ? 'Aguardando validação (atual)'
            : 'Enviar para validação',
      ),
    ),
    ```

---

### L3. Explicit `FocusTraversalGroup` grouping and `textInputAction` polish for hardware keyboard users
- **Category:** Focus and keyboard navigation
- **File:** [`work_order_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/work_order_detail_screen.dart#L374-L462)
- **Lines:** 374–462
- **Defect:** `_notesCtrl` (`maxLines: 2`, line 393) leaves `textInputAction` unspecified (defaulting to multiline newline without clear keyboard submit/dismiss hint), and logical cards (`Checklist`, `Registro de execução e materiais`, `Ações da equipe`) are not grouped with `FocusTraversalGroup` (`OrderedTraversalPolicy` / `ReadingOrderTraversalPolicy`) to guarantee predictable section traversal across responsive layouts.
- **Concrete Code Fix (`work_order_detail_screen.dart` lines 374–462):**
  Wrap logical cards (`Checklist`, `Registro de execução e materiais`, and `Ações da equipe`) in `FocusTraversalGroup(policy: ReadingOrderTraversalPolicy(), child: ...)` and configure `textInputAction: TextInputAction.done` / explicit `FocusNode` or clear `helperText` on `_notesCtrl` if single-action completion is desired.
