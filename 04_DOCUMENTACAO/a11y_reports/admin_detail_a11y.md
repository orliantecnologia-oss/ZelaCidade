# Accessibility (a11y) Audit Report — `AdminOccurrenceDetailScreen`

**Target Page:** [`admin_occurrence_detail_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart)  
**Directly Rendered Core Widgets & Theme Files Audited:**
- [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart) (`OccurrenceStatusBadge`, `PriorityBadge`, `_TonalBadge`)
- [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
- [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart) (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
- [`occurrence_timeline.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/occurrence_timeline.dart) (`OccurrenceTimelineView`, `_TimelineItem`)
- [`zela_map.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart) (`ZelaMapCanvas`)
- [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart), [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart), [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
- Supporting root/test configuration checked for text scaling, theme modes, and automated tests: [`main.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/main.dart), [`formatters.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/utils/formatters.dart), [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart)

---

## Executive Summary

| Severity | Count | Primary Categories Impacted |
| :--- | :---: | :--- |
| **Critical** | 3 | Visual & Color Contrast (WCAG 1.4.11 / 1.4.3), Focus & Keyboard Navigation (WCAG 2.1.1) |
| **High** | 6 | Semantics & Screen Readers, Tap Targets, Text Scaling, Focus Order, Automated Testing |
| **Medium** | 6 | Visual & Color Contrast, Text Scaling, Semantics, Tap Target Spacing, Keyboard UX |
| **Low** | 3 | Edge-to-Edge Scroll Padding, Decorative Semantics, Async Button Guarding |
| **Total** | **18** | All 6 WCAG/Flutter Accessibility Categories Audited |

### Passing / Compliant Baseline Highlights
- **Primary & Secondary Text Contrast:** Core text pairings (`textPrimary` / `textSecondary` on `canvas`, `surfaceElevated`, `civicTint`, `infoBg`, `warningBg`) exceed WCAG AA/AAA (7.11:1 – 18.33:1 in both Light and Dark themes). Status badge text/background pairs (`success`, `warning`, `danger`, `info`) also pass WCAG AA (4.84:1 – 8.97:1).
- **Multi-Signal Badges & Reduced Motion:** `OccurrenceStatusBadge` and `PriorityBadge` pair icons + labels + tonal color, and `AppSkeletonList` checks `MediaQuery.disableAnimationsOf(context)` to switch `ShimmerEffect` to `SolidColorEffect` while ignoring pointers and excluding placeholder semantics.
- **Standard Button Min Sizes:** `AppTheme` sets `minimumSize: Size(48, 50)` for `FilledButton` and `Size(48, 48)` for `OutlinedButton`/`TextButton`, and `ZelaMapCanvas` uses `48×48` markers.

---

## Critical Findings

### [CRIT-01] Non-Text Contrast Failure (`1.10:1` – `1.68:1`) on Input Borders, Outlined Buttons, and `Switch` OFF State (Light & Dark Modes)
- **Category:** 3. Visual and Color Contrast (WCAG 2.1 SC 1.4.11 Non-text Contrast, >= 3.0:1)
- **Locations:**
  - [`app_theme.dart#L56-L58`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L56-L58) (`ColorScheme.outline: tokens.borderSubtle`)
  - [`app_theme.dart#L130-L159`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L130-L159) (`InputDecorationTheme`)
  - [`app_theme.dart#L172-L183`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L172-L183) (`OutlinedButtonThemeData`)
  - [`app_brand_tokens.dart#L11-L12`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart#L11-L12) & [`app_brand_tokens.dart#L28-L29`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart#L28-L29)
  - Rendered in [`admin_occurrence_detail_screen.dart#L643-L765`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L643-L765) (`DropdownButtonFormField`, `TextField`, `SwitchListTile`, `OutlinedButton.icon`) and dialogs ([L147-L223](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L147-L223), [L291-L317](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L291-L317))
- **Defect:**
  1. `InputDecorationTheme` uses `fillColor: tokens.surfaceElevated` (`#FFFFFF` light / `#131A2A` dark), which is **identical** to `AppCard`'s background (`tokens.surfaceElevated`). Consequently, only `enabledBorder` (`tokens.borderSubtle`) defines the input boundary, yet `#E2E8F0` on `#FFFFFF` is **1.23:1** (Light) and `0x1FFFFFFF` (`~#313745`) on `#131A2A` is **1.46:1** (Dark).
  2. `ColorScheme.outline` is also mapped to `tokens.borderSubtle`. Material 3 `Switch` (used in `SwitchListTile` at line 750) renders its unselected thumb and track outline using `colorScheme.outline` over `surfaceContainerHighest` (`tokens.surfaceMuted`). In Light Mode, `#E2E8F0` on `#F1F5F9` is **1.10:1** (and **1.23:1** against `#FFFFFF`), rendering the OFF switch nearly invisible to low-vision users.
  3. `OutlinedButtonThemeData` uses `side: BorderSide(color: tokens.civicBorder)`, yielding **1.42:1** on `#FFFFFF` / **1.33:1** on `#F0F9FF` (Light) and **1.68:1** on `#131A2A` (Dark).
- **Concrete Code Fix:**
  Introduce a dedicated high-contrast interactive border token (`controlBorder`, >= 3.0:1) separate from decorative hairline `borderSubtle`:
  ```dart
  // In AppColors (app_brand_tokens.dart):
  static const Color lightControlOutline = Color(0xFF64748B); // 4.76:1 on #FFFFFF
  static const Color darkControlOutline = Color(0xFF94A3B8);  // 6.78:1 on #131A2A, 5.71:1 on #1E293B

  // In AppTheme._build (app_theme.dart):
  final controlOutline = isDark ? AppColors.darkControlOutline : AppColors.lightControlOutline;

  // ColorScheme:
  outline: controlOutline,
  outlineVariant: tokens.borderSubtle,

  // InputDecorationTheme:
  fillColor: tokens.canvas, // separates input surface from elevated card
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(tokens.controlRadius),
    borderSide: BorderSide(color: controlOutline, width: 1.2),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(tokens.controlRadius),
    borderSide: BorderSide(color: controlOutline, width: 1.2),
  ),

  // OutlinedButtonThemeData:
  side: BorderSide(color: primary.withValues(alpha: 0.7), width: 1.4),

  // Explicit SwitchThemeData (>= 3.0:1 when unselected):
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return onPrimary;
      return controlOutline;
    }),
    trackOutlineColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return primary;
      return controlOutline;
    }),
  ),
  ```

---

### [CRIT-02] Hardcoded `Colors.white` Pin Icon & Border Fail Contrast (`2.54:1`) in Dark Mode (`ZelaMapCanvas`)
- **Category:** 3. Visual and Color Contrast (WCAG 1.4.11 Non-text Contrast & 1.4.3)
- **Locations:**
  - [`zela_map.dart#L114-L125`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L114-L125)
  - Rendered at [`admin_occurrence_detail_screen.dart#L600-L606`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L600-L606)
- **Defect:** `ZelaMapCanvas` paints `selectedPin` with `color: primary` (`Theme.of(context).colorScheme.primary`), while hardcoding `Colors.white` for both the `Icon(LucideIcons.mapPin)` and `Border.all`. In Dark Mode, `colorScheme.primary` is `AppColors.darkPrimary` (`#60A5FA`), giving `#FFFFFF` on `#60A5FA` a contrast ratio of **2.54:1** (failing >= 3.0:1 and >= 4.5:1).
- **Concrete Code Fix:**
  ```dart
  // zela_map.dart (lines 50, 111-127)
  final colorScheme = Theme.of(context).colorScheme;
  final primary = colorScheme.primary;
  final onPrimary = colorScheme.onPrimary;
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
      color: onPrimary, // #FFFFFF on #1E40AF (8.72:1 Light), #0B0F17 on #60A5FA (7.54:1 Dark)
    ),
  )
  ```

---

### [CRIT-03] Map Markers & Map Interactions Are Unreachable by Keyboard/Switch Devices and Have Mismatched Click Semantics
- **Category:** 5. Focus and Keyboard Navigation + 1. Semantics (WCAG 2.1.1 Keyboard, 4.1.2 Name, Role, Value)
- **Locations:**
  - [`zela_map.dart#L75-L134`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L75-L134)
  - [`zela_map.dart#L199-L222`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L199-L222)
- **Defect:**
  1. `_buildOccurrenceMarker` wraps a `GestureDetector` directly inside `Semantics` without a `FocusNode`, `FocusableActionDetector`, or `InkWell`/`ActivateIntent` handler, making interactive map markers completely inaccessible via hardware keyboard (`Tab`/`Enter`/`Space`) or switch access.
  2. `GestureDetector.onTap` is always non-null (`() => onSelectOccurrence?.call(occ)`), even when `onSelectOccurrence == null` (`button: false`), exposing a bogus tap action in the semantic tree.
  3. `FlutterMap` exposes no accessible zoom controls or semantic coordinate summary for keyboard-only and screen-reader users when `interactive == true` (as on `AdminOccurrenceDetailScreen`).
- **Concrete Code Fix:**
  ```dart
  // zela_map.dart — Marker widget with FocusableActionDetector:
  final isInteractive = onSelectOccurrence != null;
  return Marker(
    point: LatLng(lat, lng),
    width: 48,
    height: 48,
    child: Semantics(
      button: isInteractive,
      label: 'Ocorrência ${occ.protocol}: ${occ.title}',
      child: FocusableActionDetector(
        enabled: isInteractive,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onSelectOccurrence?.call(occ);
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isInteractive ? () => onSelectOccurrence!(occ) : null,
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: category.color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(category.iconData, size: 16, color: Colors.white),
            ),
          ),
        ),
      ),
    ),
  );
  ```
  Additionally, attach a `MapController` to `ZelaMapCanvas` (convert to `StatefulWidget` when `interactive`) and render `>= 48×48` accessible zoom in/out `IconButton`s (`tooltip: 'Aproximar mapa'`, `'Afastar mapa'`) plus a top-level `Semantics(container: true, label: 'Mapa geográfico em latitude ${centerLat.toStringAsFixed(4)}, longitude ${centerLng.toStringAsFixed(4)}')`.

---

## High Findings

### [HIGH-01] 5-Step Citizen Milestone Bar Conveys State Only via Color, Fails Non-Text Contrast (`1.10:1`), and Truncates Labels
- **Category:** 1. Semantics, 3. Visual & Color Contrast (WCAG 1.4.1 Use of Color, 1.4.11), and 4. Text Scaling
- **Locations:**
  - [`occurrence_timeline.dart#L33-L73`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/occurrence_timeline.dart#L33-L73)
  - Rendered at [`admin_occurrence_detail_screen.dart#L614-L618`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L614-L618)
- **Defect:**
  1. **Color-only + Missing Semantics:** Milestone completion/active state relies exclusively on fill color (`primary`/`warning` vs `surfaceMuted`) and text weight/color (`textPrimary` `w700` vs `textMuted` `w500`). Screen readers receive only 5 unrelated text strings (`Recebida`, `Em análise`, `Encaminhada`, `Em campo`, `Finalizada`) with zero state information (completed vs current vs upcoming).
  2. **Non-text Contrast Failure:** Inactive progress bars use `tokens.surfaceMuted` (`#F1F5F9` light / `#1E293B` dark) on `AppCard` (`#FFFFFF` light / `#131A2A` dark), giving **1.10:1** (Light) and **1.19:1** (Dark) contrast — far below WCAG 1.4.11's **3.0:1**.
  3. **Text Clipping:** 5 `Expanded` columns in one horizontal `Row` apply `maxLines: 1, overflow: TextOverflow.ellipsis`. On mobile (`390dp`, `~60dp` per step) or scaled text (`1.3x`–`2.0x`), labels like `'Encaminhada'` and `'Em análise'` truncate.
- **Concrete Code Fix:**
  ```dart
  // occurrence_timeline.dart (replace lines 33-73):
  // Add step indicator icon/ring + Semantics + responsive Wrap/LayoutBuilder
  final stepIndex = milestone.stepIndex;
  final isCompleted = stepIndex < activeStep;
  final isCurrent = stepIndex == activeStep;
  final stateDesc = isCurrent
      ? 'etapa atual'
      : (isCompleted ? 'concluída' : 'pendente');

  Semantics(
    container: true,
    selected: isCurrent,
    label: 'Marco ${stepIndex + 1} de 5: ${milestone.label}, $stateDesc',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: (isCompleted || isCurrent)
                  ? (currentStatus == OccurrenceStatus.closedWithoutExecution
                      ? tokens.warning
                      : primary)
                  : tokens.surfaceMuted,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: (isCompleted || isCurrent)
                    ? Colors.transparent
                    : Theme.of(context).colorScheme.outline, // >= 3.0:1
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCompleted || isCurrent) ...[
              Icon(
                isCompleted ? LucideIcons.check : LucideIcons.circleDot,
                size: 12,
                color: currentStatus == OccurrenceStatus.closedWithoutExecution
                    ? tokens.warning
                    : primary,
              ),
              const SizedBox(width: 3),
            ],
            Flexible(
              child: Text(
                milestone.label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: (isCompleted || isCurrent)
                          ? tokens.textPrimary
                          : tokens.textSecondary,
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ),
          ],
        ),
      ],
    ),
  )
  ```
  On narrow screens or large text scale (`MediaQuery.textScalerOf(context).scale(1) > 1.2 || constraints.maxWidth < 460`), lay the 5 milestones out in a `Wrap` or vertical compact list so zero labels truncate.

---

### [HIGH-02] `_openDuplicateDialog` Omits `SingleChildScrollView`, Causing Overflow & Clipping on Large Text Scales
- **Category:** 4. Text Scaling (WCAG 1.4.4 Resize Text)
- **Location:** [`admin_occurrence_detail_screen.dart#L285-L330`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L285-L330)
- **Defect:** Unlike `_openCreateWorkOrderDialog` (line 142, which uses `SingleChildScrollView`), `_openDuplicateDialog` passes a bare `Column(mainAxisSize: MainAxisSize.min)` directly to `AlertDialog.content`. At `1.35x`–`2.0x` font scaling or when the soft keyboard is visible on mobile/tablet, this causes a vertical `RenderFlex` overflow and clips the justification `TextField`.
- **Concrete Code Fix:**
  ```dart
  // admin_occurrence_detail_screen.dart (line 287)
  content: SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // existing fields
      ],
    ),
  ),
  ```

---

### [HIGH-03] Missing `visualDensity: VisualDensity.standard` Shrinks `AppBar` Back Button & `IconButton`s to `40×40 dp` on Desktop
- **Category:** 2. Tap Targets (WCAG 2.5.5 Target Size / Platform Guidelines >= 44×44 Web/iOS, >= 48×48 Android)
- **Locations:**
  - [`app_theme.dart#L92-L119`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L92-L119)
  - [`admin_occurrence_detail_screen.dart#L364`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L364) (`AppBar` automatic leading `BackButton` / `IconButton`)
- **Defect:** `AppTheme._build` does not specify `visualDensity`, so `ThemeData` defaults to `VisualDensity.adaptivePlatformDensity`. On Desktop (`Windows`, `macOS`, `Linux` — primary runtime targets of `03_PAINEL_ADMINISTRATIVO`), Flutter resolves `adaptivePlatformDensity` to `VisualDensity.compact` (`-2` = `-8 dp`), shrinking `IconButton` constraints (including `AppBar`'s leading back button) from `48×48 dp` to **`40×40 dp`**, violating minimum 44×44 / 48×48 tap target standards.
- **Concrete Code Fix:**
  ```dart
  // app_theme.dart inside ThemeData(...)
  visualDensity: VisualDensity.standard,
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
    ),
  ),
  ```

---

### [HIGH-04] Responsive Two-Column `Row` Lacks `FocusTraversalGroup`, Causing Cross-Column Tab Ping-Pong
- **Category:** 5. Focus and Keyboard Navigation (WCAG 1.3.2 Meaningful Sequence, 2.4.3 Focus Order)
- **Location:** [`admin_occurrence_detail_screen.dart#L398-L435`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L398-L435)
- **Defect:** In desktop/wide layout (`constraints.maxWidth >= 980`), `leftCol` and `rightCol` sit inside a `Row` without `FocusTraversalGroup`. Flutter's default `ReadingOrderTraversalPolicy` sorts focusable descendants across the entire screen by vertical/horizontal geometry, causing keyboard `Tab` focus to jump back and forth between left-column actions (`Emitir Ordem de Serviço`, `Aplicar sugestão`, map) and right-column form controls (`Novo status`, `Prioridade`, `Justificativa`).
- **Concrete Code Fix:**
  ```dart
  // admin_occurrence_detail_screen.dart (lines 427-434)
  return FocusTraversalGroup(
    policy: OrderedTraversalPolicy(),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 6,
          child: FocusTraversalOrder(
            order: const NumericFocusOrder(1),
            child: FocusTraversalGroup(child: leftCol),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          flex: 5,
          child: FocusTraversalOrder(
            order: const NumericFocusOrder(2),
            child: FocusTraversalGroup(child: rightCol),
          ),
        ),
      ],
    ),
  );
  ```

---

### [HIGH-05] Missing Section Headers (`header: true`), Contextless Badges, Silent Loading/Error States, & Lost Focus on AI Decision
- **Category:** 1. Semantics and Screen Readers (WCAG 1.3.1 Info & Relationships, 4.1.3 Status Messages)
- **Locations:**
  - [`admin_occurrence_detail_screen.dart#L366-L385`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L366-L385), [`L469-L483`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L469-L483), [`L538-L541`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L538-L541), [`L558-L595`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L558-L595), [`L608-L611`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L608-L611), [`L638-L641`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L638-L641), [`L732-L736`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L732-L736), [`L745-L748`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L745-L748)
  - [`app_badges.dart#L34-L40`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart#L34-L40), [`L65-L71`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart#L65-L71)
  - [`app_state_views.dart#L19-L55`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L19-L55), [`L117-L121`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L117-L121), [`L212-L260`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L212-L260)
- **Defect:**
  1. None of the 5 major headings (`occ.title`, `'Sugestão assistida por IA...'`, `'Histórico completo (visão interna)'`, `'Classificação e Encaminhamento'`, `'Comunicação e Notas (RN008)'`) nor `AppEmptyState.title` / `AppErrorView` title set `Semantics(header: true)`.
  2. `OccurrenceStatusBadge` and `PriorityBadge` announce only bare values (e.g., `'Em triagem'`, `'Alta'`) without prefixes (`'Status: ...'`, `'Prioridade: ...'`); `occ.protocol` lacks `'Protocolo ...'`.
  3. `AppSkeletonList` wraps the loading UI in `ExcludeSemantics` with no outer `Semantics(container: true, liveRegion: true, label: 'Carregando dados...')`, leaving screen readers silent. `AppErrorView` also lacks `liveRegion: true`.
  4. When `'Aplicar sugestão'` or `'Descartar'` is pressed (lines 558–589), both buttons unmount and are replaced by `Text('Decisão humana registrada: ...')` without `Semantics(container: true, liveRegion: true)` or focus handoff, causing keyboard focus loss and zero announcement. Similarly, `'Salvando...'` (`line 735`) is not announced via a live region.
- **Concrete Code Fix:**
  ```dart
  // app_badges.dart — Add semantic prefix via MergeSemantics / Semantics(label:)
  Semantics(
    container: true,
    label: 'Status: ${status.label}',
    child: ExcludeSemantics(
      child: _TonalBadge(...),
    ),
  )

  // PriorityBadge:
  Semantics(
    container: true,
    label: 'Prioridade: ${priority.label}',
    child: ExcludeSemantics(
      child: _TonalBadge(...),
    ),
  )

  // app_state_views.dart — AppSkeletonList & AppErrorView:
  Semantics(
    container: true,
    liveRegion: true,
    label: 'Carregando lista de conteúdo',
    child: ExcludeSemantics(child: Skeletonizer(...)),
  )

  // admin_occurrence_detail_screen.dart — Section headings & AI live region:
  Semantics(
    header: true,
    child: Text(occ.title, style: Theme.of(context).textTheme.headlineSmall),
  )

  // AI decision result:
  Semantics(
    container: true,
    liveRegion: true,
    child: Text(
      'Decisão humana registrada: ${ai.humanDecision == 'accepted' ? 'Aceita' : 'Descartada'}',
      style: Theme.of(context).textTheme.labelMedium,
    ),
  )
  ```

---

### [HIGH-06] Automated Accessibility Tests Omit `androidTapTargetGuideline`, `iOSTapTargetGuideline`, Dark Mode, Mobile Checks, and Dialog States
- **Category:** 6. Automated Accessibility Testing
- **Location:** [`widget_test.dart#L51-L94`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/test/widget_test.dart#L51-L94)
- **Defect:** Running `flutter test test/widget_test.dart` passed on Desktop Light (`1280×820`), but inspection confirms major blind spots:
  1. `androidTapTargetGuideline` and `iOSTapTargetGuideline` are never asserted.
  2. `AppTheme.dark` is never tested (leaving `[CRIT-01]` and `[CRIT-02]` undetected).
  3. On the Mobile `390×844` (`textScale: 1.3`) pass (lines 78–89), **none** of the `meetsGuideline(...)` checks are executed.
  4. Loading (`AppSkeletonList`), Error (`AppErrorView`), Empty (`AppEmptyState`), and Dialog (`_openCreateWorkOrderDialog`, `_openDuplicateDialog`) states are never tested for accessibility or overflow at `1.3x`/`2.0x`.
  5. `GoogleFonts.config.allowRuntimeFetching = false` emits missing font asset errors during test runs because `PlusJakartaSans` `.ttf` files are not bundled in test assets (meaning `textContrastGuideline` ran on fallback Ahem/test metrics instead of real font geometry).
- **Concrete Code Fix:**
  ```dart
  // widget_test.dart — Full matrix a11y verification helper:
  Future<void> expectMeetsAllA11yGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  }

  // Inside test loop — test BOTH AppTheme.light and AppTheme.dark,
  // AND run expectMeetsAllA11yGuidelines(tester) on Mobile 390x844 @ textScale 1.3 & 2.0,
  // plus tap 'Emitir Ordem de Serviço' / 'Vincular duplicidade' to assert dialog guidelines.
  ```

---

## Medium Findings

### [MED-01] `AppColors.lightTextMuted` (`#64748B`) Fails AA Text Contrast (`4.34:1`) on `lightSurfaceMuted` (`#F1F5F9`)
- **Category:** 3. Visual and Color Contrast (WCAG 1.4.3 Contrast Minimum >= 4.5:1)
- **Locations:**
  - [`app_brand_tokens.dart#L21`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart#L21) (`lightTextMuted = Color(0xFF64748B)`)
  - [`occurrence_timeline.dart#L57-L61`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/occurrence_timeline.dart#L57-L61) & [`occurrence_timeline.dart#L163`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/occurrence_timeline.dart#L163) (`11px` `labelSmall`)
  - [`app_theme.dart#L133`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L133) (`hintStyle`)
- **Defect:** `#64748B` achieves **4.34:1** against `lightSurfaceMuted` (`#F1F5F9`, failing 4.5:1), **4.55:1** on `lightCanvas` (`#F8FAFC`), and **4.76:1** on `lightSurface` (`#FFFFFF`), which leaves zero margin for anti-aliased `11px` `labelSmall` text.
- **Concrete Code Fix:**
  ```dart
  // app_brand_tokens.dart (line 21)
  static const Color lightTextMuted = Color(0xFF526071); // 5.86:1 on #F1F5F9, 6.14:1 on #F8FAFC, 6.42:1 on #FFFFFF
  ```

---

### [MED-02] `applySafeTextScaler` Caps System Scaling at `1.35x` Instead of `2.0x` (WCAG 1.4.4)
- **Category:** 4. Text Scaling (WCAG 1.4.4 Resize Text — up to 200%)
- **Locations:**
  - [`formatters.dart#L137-L146`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/utils/formatters.dart#L137-L146)
  - [`main.dart#L47`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/main.dart#L47)
- **Defect:** `applySafeTextScaler` clamps `MediaQuery.textScalerOf(context)` to `maxScaleFactor: 1.35`. Users configuring Android/iOS/OS accessibility font scaling to `1.5x`–`2.0x` are blocked from scaling above 135%.
- **Concrete Code Fix:**
  ```dart
  // formatters.dart (lines 138-141)
  final clamped = MediaQuery.textScalerOf(context).clamp(
    minScaleFactor: 0.90,
    maxScaleFactor: 2.0,
  );
  ```

---

### [MED-03] Single-Line Truncation & Unconstrained Map Overlay Pill Clip Critical Content at Large Text Scales
- **Category:** 4. Text Scaling
- **Locations:**
  - [`zela_map.dart#L135-L167`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L135-L167) (`Positioned(left: 10, bottom: 10)` without `right: 10` or `Flexible`)
  - [`admin_occurrence_detail_screen.dart#L789-L807`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L789-L807) (comment header `Row` truncating `'Interno (RN008)'` / `'Público'`)
  - [`admin_occurrence_detail_screen.dart#L161-L165`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L161-L165), [`L191-L195`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L191-L195), [`L300-L304`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L300-L304), [`L651-L655`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L651-L655), [`L682-L686`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L682-L686), [`L705-L709`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L705-L709) (`DropdownMenuItem` `maxLines: 1`)
  - [`app_badges.dart#L147-L158`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart#L147-L158) (`_TonalBadge` `maxLines: 1`)
  - [`occurrence_timeline.dart#L149-L166`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/occurrence_timeline.dart#L149-L166) (`_TimelineItem` header `Row`)
- **Defect:** Unconstrained `Positioned` pill in `ZelaMapCanvas` can overflow horizontally at `1.35x`–`2.0x` on mobile. In comments, placing author + visibility (`Interno (RN008)` / `Público`) inside an `Expanded` single-line `Text` can ellipsize away the internal-vs-public distinction. Hard `maxLines: 1` in badges and dropdown items clips status/department names.
- **Concrete Code Fix:**
  ```dart
  // zela_map.dart (lines 135-167):
  Positioned(
    left: 10,
    right: 10,
    bottom: 10,
    child: Align(
      alignment: Alignment.bottomLeft,
      child: Container(
        ...,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(...),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                usePublicCoordinates
                    ? 'Localização aproximada (Privacidade ativa)'
                    : 'Coordenada operacional precisa',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: tokens.textPrimary),
              ),
            ),
          ],
        ),
      ),
    ),
  )

  // admin_occurrence_detail_screen.dart (comment header lines 789-807):
  Wrap(
    spacing: 8,
    runSpacing: 4,
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        '${c.authorName} • ${c.isInternal ? 'Interno (RN008)' : 'Público'}',
        style: Theme.of(context).textTheme.labelMedium,
      ),
      Text(
        AppFormatters.dateTime(c.createdAt),
        style: Theme.of(context).textTheme.labelSmall?.tabular,
      ),
    ],
  )
  ```
  Also allow `maxLines: 2` (or omit `maxLines: 1`) in `_TonalBadge` and `DropdownMenuItem` texts (providing `itemHeight: null` on `DropdownButtonFormField`).

---

### [MED-04] Missing `MergeSemantics` on Comment Cards & Timeline Items + Disappearing `hintText` for RN007
- **Category:** 1. Semantics and Screen Readers
- **Locations:**
  - [`admin_occurrence_detail_screen.dart#L715-L722`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L715-L722), [`L759-L765`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L759-L765), [`L778-L813`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L778-L813)
  - [`occurrence_timeline.dart#L106-L198`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/occurrence_timeline.dart#L106-L198)
- **Defect:**
  1. Comment cards and `_TimelineItem` cards contain read-only metadata + body without `MergeSemantics`, requiring 3–4 separate screen-reader swipes per card.
  2. `_internalReasonCtrl` (`line 720`) places the critical RN007 rule (`'Obrigatória ao suspender ou encerrar sem execução'`) in `hintText`, which disappears as soon as text is entered.
  3. `_commentCtrl` (`line 763`) uses generic `labelText: 'Mensagem'` without reflecting the `_commentIsInternal` toggle state right in the field's label/helper.
- **Concrete Code Fix:**
  ```dart
  // Wrap comment Container (line 779) and _TimelineItem IntrinsicHeight (line 106) with:
  MergeSemantics(child: Container(...))

  // _internalReasonCtrl (lines 715-722):
  TextField(
    controller: _internalReasonCtrl,
    maxLines: 2,
    textInputAction: TextInputAction.next,
    decoration: const InputDecoration(
      labelText: 'Justificativa técnica interna (auditoria / RN007)',
      helperText: 'Obrigatória ao suspender ou encerrar sem execução',
      helperMaxLines: 2,
    ),
  )

  // _commentCtrl (lines 759-765):
  TextField(
    controller: _commentCtrl,
    maxLines: 3,
    decoration: InputDecoration(
      labelText: _commentIsInternal
          ? 'Nota interna (oculta ao cidadão)'
          : 'Mensagem pública ao cidadão',
    ),
  )
  ```

---

### [MED-05] AI Action `Wrap` Omits `runSpacing`, Resulting in `0 dp` Vertical Gap When Buttons Stack
- **Category:** 2. Tap Targets (WCAG 2.5.8 Target Spacing)
- **Location:** [`admin_occurrence_detail_screen.dart#L554-L589`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L554-L589)
- **Defect:** `Wrap(spacing: 8)` lacks `runSpacing`. When `'Aplicar sugestão'` and `'Descartar'` wrap onto two rows on narrow viewports or scaled fonts, the buttons sit flush with `0 dp` vertical spacing, increasing mis-tap likelihood.
- **Concrete Code Fix:**
  ```dart
  // admin_occurrence_detail_screen.dart (line 554)
  Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [ ... ],
  )
  ```

---

### [MED-06] Weak Keyboard Focus Indicators, Missing `textInputAction`, No `onDrag` Keyboard Dismissal, & Uncleared Focus Before Dialogs
- **Category:** 5. Focus and Keyboard Navigation (WCAG 2.4.7 Focus Visible)
- **Locations:**
  - [`app_theme.dart#L160-L193`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L160-L193)
  - [`admin_occurrence_detail_screen.dart#L122`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L122), [`L147`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L147), [`L218`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L218), [`L269`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L269), [`L313`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L313), [`L394`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L394), [`L715-L765`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L715-L765)
- **Defect:**
  1. `FilledButton`, `OutlinedButton`, and `TextButton` rely on low-alpha default M3 focus overlays without a clear `WidgetState.focused` border/ring (`>= 3:1` contrast) on Dark `#131A2A` / Light `#FFFFFF`.
  2. None of the 6 `TextField`s specify `textInputAction`, `SingleChildScrollView` lacks `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag`, and `_openCreateWorkOrderDialog` / `_openDuplicateDialog` don't call `FocusManager.instance.primaryFocus?.unfocus()` prior to `showDialog`.
- **Concrete Code Fix:**
  ```dart
  // app_theme.dart — Add visible focus ring via ButtonStyle.side in Filled/Outlined/TextButton themes:
  side: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.focused)) {
      return BorderSide(color: tokens.textPrimary, width: 2.2);
    }
    return BorderSide(color: primary.withValues(alpha: 0.7), width: 1.4); // for OutlinedButton
  }),

  // admin_occurrence_detail_screen.dart:
  // 1) Before showDialog in _openCreateWorkOrderDialog & _openDuplicateDialog:
  FocusManager.instance.primaryFocus?.unfocus();
  // 2) SingleChildScrollView (line 394):
  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
  // 3) Single-line / sequential TextFields:
  textInputAction: TextInputAction.next,
  ```

---

## Low Findings

### [LOW-01] Fixed Bottom Scroll Padding Ignores `MediaQuery.viewPaddingOf(context).bottom` in Edge-to-Edge Mode
- **Category:** 4. Text Scaling & Layout Safe Area
- **Location:** [`admin_occurrence_detail_screen.dart#L395`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L395)
- **Defect:** `SingleChildScrollView` uses `padding: const EdgeInsets.all(20)` rather than `edgeToEdgeScrollPadding(...)` ([`formatters.dart#L122-L134`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/utils/formatters.dart#L122-L134)), allowing the last comment card at the bottom to sit behind system navigation/gesture bars under Android edge-to-edge rendering.
- **Concrete Code Fix:**
  ```dart
  padding: edgeToEdgeScrollPadding(context, horizontal: 20, top: 20, extraBottom: 24),
  ```

---

### [LOW-02] Explicit `ExcludeSemantics` Missing on `AppEmptyState` Vector Emblem & Generic `selectedPin` Label
- **Category:** 1. Semantics and Screen Readers
- **Locations:**
  - [`app_state_views.dart#L89-L115`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L89-L115)
  - [`zela_map.dart#L106-L107`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_map.dart#L106-L107)
- **Defect:** `AppEmptyState`'s decorative `CustomPaint` + circular icon relies on implicit exclusion rather than an explicit `ExcludeSemantics` wrapper. `ZelaMapCanvas`'s `selectedPin` emits `'Local selecionado no mapa'` without context of the inspected occurrence or coordinates.
- **Concrete Code Fix:** Wrap `AppEmptyState`'s `SizedBox(width: 132, height: 132, ...)` in `ExcludeSemantics`, and add an optional `selectedPinLabel` parameter to `ZelaMapCanvas` (e.g., `'Local da ocorrência ${occ.protocol}'`).

---

### [LOW-03] Unprotected Async Submit/Review Buttons (`_sendComment`, `reviewAiSuggestion`) Allow Duplicate Activation
- **Category:** 5. Focus and Keyboard Navigation / Operability
- **Location:** [`admin_occurrence_detail_screen.dart#L95-L120`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L95-L120), [`L558-L588`](file:///C:/Users/SnyX/Desktop/ZelaCidade/03_PAINEL_ADMINISTRATIVO/lib/features/triage/presentation/admin_occurrence_detail_screen.dart#L558-L588)
- **Defect:** Unlike `_saveTriage` (`_saving`), `_sendComment` and the AI decision buttons do not guard against rapid double-taps or repeated `Enter`/`Space` keyboard activation while awaiting asynchronous repository calls.
- **Concrete Code Fix:** Introduce `_sendingComment` and `_reviewingAi` state flags, pass `onPressed: _sendingComment ? null : () => _sendComment(occ)` (and disable both AI buttons while `_reviewingAi` is true), and announce completion cleanly.
