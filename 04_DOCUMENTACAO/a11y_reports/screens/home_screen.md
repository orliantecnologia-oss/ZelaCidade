# Accessibility (a11y) Audit Report — `HomeScreen` & `CitizenShell`

**Target Scope:**
- [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart) (`HomeScreen`)
- [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart) (`CitizenShell`)
- Direct sub-widgets & theme/tests inspected:
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
  - [`zela_brand.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_brand.dart) (`CristoItaperunaHero`)
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart) (`OccurrenceStatusBadge`, `InstitutionalBanner`)
  - [`app_image.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_image.dart) (`AppAttachmentPreview`)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) (`AppColors`, `AppBrandTokens`)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart) (`AppTheme`)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart)

**Summary:** 10 findings (1 Critical, 4 High, 3 Medium, 2 Low).

---

## Critical

### 1. Fixed `height: 68` on `_ModernCitizenBottomBar` and `_BottomNavSlot` causes overflow/clipping at large text scales
- **File:** [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L194-L196), [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L298-L341)
- **Category:** Text Scaling (WCAG 1.4.4 Resize Text)
- **Defect:** `_ModernCitizenBottomBar` constrains the navigation row to `SizedBox(height: 68)` and `_BottomNavSlot` constrains each tab's `Column` to `SizedBox(height: 68)` with `Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)`. When users increase the system text scale factor (e.g., 2.0x–3.0x), the `Column` overflows vertically (`RenderFlex overflowed`) and longer labels like `'Notificações'` truncate with an ellipsis even at moderate scales on 360–390dp screens.
- **Code Fix:**
```dart
// In _ModernCitizenBottomBar (replace SizedBox(height: 68, ...)):
child: ConstrainedBox(
  constraints: const BoxConstraints(minHeight: 68),
  child: IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [ ... ],
    ),
  ),
),

// In _BottomNavSlot (replace SizedBox(height: 68, ...)):
child: ConstrainedBox(
  constraints: const BoxConstraints(minHeight: 68),
  child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // ... icon container ...
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            label,
            textAlign: TextAlign.center,
            softWrap: true,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
          ),
        ),
      ],
    ),
  ),
),
```

---

## High

### 2. Dark Mode icon contrast failure inside Hero CTA button (`#60A5FA` on `#E3F2FD`)
- **File:** [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L588-L600)
- **Category:** Visual & Color Contrast (WCAG 1.4.11 Non-text Contrast)
- **Defect:** Inside `_buildCristoHeroCard`, the `FilledButton` uses a hardcoded light background (`Colors.white`) and a hardcoded light-blue icon badge (`Color(0xFFE3F2FD)`), while coloring `LucideIcons.megaphone` with `primary` (`Theme.of(context).colorScheme.primary`). In Dark Mode, `primary` resolves to `AppColors.darkPrimary` (`#60A5FA`), resulting in a ~2.2:1 contrast ratio against `#E3F2FD` (fails the 3:1 minimum for UI components/icons).
- **Code Fix:**
```dart
Container(
  width: 30,
  height: 30,
  decoration: const BoxDecoration(
    color: AppColors.lightPrimarySoft, // 0xFFE3F2FD
    shape: BoxShape.circle,
  ),
  child: const Icon(
    LucideIcons.megaphone,
    size: 16,
    color: AppColors.lightPrimary, // 0xFF0D47A1 (~7.5:1 on #E3F2FD in both themes)
  ),
),
```

### 3. Duplicate and conflicting semantics on `NavigationRail` FAB and center `+` bottom bar button
- **File:** [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L101-L115), [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L212-L246)
- **Category:** Semantics & Screen Readers
- **Defect:**
  1. On `NavigationRail.leading` (lines 101–115), `FloatingActionButton(tooltip: 'Comunicar problema')` already exposes button semantics and its tooltip label, but is wrapped in `Semantics(button: true, label: 'Comunicar problema urbano')` without excluding child semantics, creating duplicate/conflicting semantic labels.
  2. On the bottom bar's center `+` button (lines 212–246), `Semantics(button: true, label: 'Nova solicitação. Comunicar problema urbano.')` wraps `Tooltip(message: 'Comunicar problema', child: InkWell(...))`, exposing both `Semantics.label` and `Tooltip.message` in the semantics tree.
- **Code Fix:**
```dart
// NavigationRail leading (remove outer Semantics wrapper and use a single tooltip):
leading: Padding(
  padding: const EdgeInsets.symmetric(vertical: 12),
  child: FloatingActionButton(
    heroTag: 'rail_report_btn',
    tooltip: 'Comunicar problema urbano',
    backgroundColor: Theme.of(context).colorScheme.primary,
    foregroundColor: Theme.of(context).colorScheme.onPrimary,
    elevation: 2,
    onPressed: () => _onReportTap(context),
    child: const Icon(LucideIcons.plus),
  ),
),

// Center '+' button in _ModernCitizenBottomBar:
Semantics(
  button: true,
  label: 'Nova solicitação. Comunicar problema urbano.',
  child: Tooltip(
    message: 'Comunicar problema',
    excludeFromSemantics: true,
    child: InkWell(
      onTap: onAddTap,
      borderRadius: BorderRadius.circular(28),
      child: ExcludeSemantics(
        child: Container(
          // ... existing container & icon ...
        ),
      ),
    ),
  ),
),
```

### 4. Redundant child semantics in `_BottomNavSlot` and missing unread count for screen readers
- **File:** [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L126-L132), [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L249-L255), [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L292-L345)
- **Category:** Semantics & Screen Readers / Visual & Color Contrast (WCAG 1.3.1, 1.4.1)
- **Defect:**
  1. `_BottomNavSlot` wraps `InkWell(... Text(label))` in `Semantics(button: true, selected: selected, label: label)` without excluding child `Text` semantics, causing screen readers to announce the label twice (e.g., `"Início, Início"`).
  2. When `unreadCount > 0`, both `_BottomNavSlot` (`Badge(isLabelVisible: showBadge, smallSize: 8)`) and `NavigationRailDestination` (`Badge(isLabelVisible: unreadCount > 0)`) display only a visual dot without exposing the unread status or count to screen readers.
- **Code Fix:**
```dart
// Pass unreadCount to _BottomNavSlot (instead of only bool showBadge):
final semanticLabel = unreadCount > 0
    ? '$label, $unreadCount não lidas'
    : label;

return Expanded(
  child: Semantics(
    button: true,
    selected: selected,
    label: semanticLabel,
    child: InkWell(
      onTap: onTap,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          // ... existing icon + Badge + Text ...
        ),
      ),
    ),
  ),
);

// And in NavigationRailDestination (lines 126-132):
NavigationRailDestination(
  icon: Badge.count(
    count: unreadCount,
    isLabelVisible: unreadCount > 0,
    child: const Icon(LucideIcons.bell),
  ),
  label: const Text('Notificações'),
),
```

### 5. Missing automated accessibility tests (`meetsGuideline`) for `CitizenShell` and `HomeScreen` modal/error/empty states
- **File:** [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L155-L161)
- **Category:** Automated Accessibility Testing
- **Defect:** `widget_test.dart` verifies `HomeScreen` against `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, and `textScale: 2.0`, but `CitizenShell` (narrow bottom bar, wide `NavigationRail`, and `_OfflineSyncBanner`) is not tested at all. Additionally, `HomeScreen`'s `_openProtocolSearch` bottom sheet, error state, and empty state are not covered by `meetsGuideline(...)`.
- **Code Fix:** Add a test in `widget_test.dart` (or a dedicated `a11y_test.dart`) that pumps `CitizenShell` (e.g., via `GoRouter` with `StatefulShellRoute`) at 390x844 (narrow), 800x844 (wide), and `textScale: 2.0`, and verifies `meetsGuideline` on both `CitizenShell` and `HomeScreen`'s protocol search bottom sheet.

---

## Medium

### 6. Announcement card and `_RecentOccurrenceCard` omit visible metadata from screen reader announcements
- **File:** [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L312-L382), [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L947-L1034)
- **Category:** Semantics & Screen Readers
- **Defect:** `AppPressable` defaults to `excludeChildSemantics: true`. As a result:
  - On the announcement card (line 314), `semanticLabel: 'Abrir comunicado: ${top.title}'` hides `top.originLabel` and `top.body` from screen readers.
  - On `_RecentOccurrenceCard` (line 949), `semanticLabel: '${occurrence.title}, bairro ${neighborhood.name}, status ${occurrence.status.label}'` hides the relative timestamp (`AppFormatters.relativeTime(occurrence.updatedAt)`) and support count (`occurrence.supportCount`).
- **Code Fix:**
```dart
// Announcement card (line 314):
semanticLabel: 'Abrir comunicado de ${top.originLabel}: ${top.title}. ${top.body}',

// _RecentOccurrenceCard (line 949):
semanticLabel:
    '${occurrence.title}, bairro ${neighborhood.name}, '
    '${AppFormatters.relativeTime(occurrence.updatedAt)}, '
    'status ${occurrence.status.label}, '
    '${AppFormatters.integer(occurrence.supportCount)} apoios',
```

### 7. `_OfflineSyncBanner` lacks a semantic live region for dynamic connectivity/sync updates
- **File:** [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L350-L399)
- **Category:** Semantics & Screen Readers (WCAG 4.1.3 Status Messages)
- **Defect:** `_OfflineSyncBanner` appears and updates dynamically when `isOffline` or `pendingCount` changes, but does not use `Semantics(container: true, liveRegion: true)` so screen readers are not automatically notified of offline or pending-sync status changes.
- **Code Fix:**
```dart
Expanded(
  child: Semantics(
    container: true,
    liveRegion: true,
    child: Text(
      isOffline
          ? 'Sem internet — novos envios ficam salvos na fila local ($pendingCount pendente(s)).'
          : '$pendingCount registro(s) salvo(s) aguardando sincronização.',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w600,
          ),
    ),
  ),
),
```

### 8. Hero CTA label (`'Comunicar problema'`) and `_QuickActionTile` hints use `maxLines: 1` with ellipsis
- **File:** [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L603-L611), [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L847-L857)
- **Category:** Text Scaling
- **Defect:** `'Comunicar problema'` inside `_buildCristoHeroCard` has `maxLines: 1, overflow: TextOverflow.ellipsis`, which can truncate at `textScale >= 2.0` on narrow screens. Similarly, `_QuickActionTile` hints have `maxLines: 1` in the 2-column grid (active up to `textScale < 1.65`), risking truncation on 320–360dp viewports.
- **Code Fix:**
```dart
// In _buildCristoHeroCard (line 603):
Flexible(
  child: Text(
    'Comunicar problema',
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.lightTextPrimary,
          fontWeight: FontWeight.w700,
        ),
  ),
),

// In _QuickActionTile (line 847):
Text(
  hint,
  maxLines: 2,
  overflow: TextOverflow.ellipsis,
  textAlign: TextAlign.center,
  style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontSize: 11,
        color: tokens.textSecondary,
        fontWeight: FontWeight.w500,
      ),
),
```

---

## Low

### 9. Generic section action labels (`'Ver todas'`, `'Comunicados'`) lack context for screen reader link/button navigation
- **File:** [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L243-L247), [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L288-L292), [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L893-L906)
- **Category:** Semantics & Screen Readers (WCAG 2.4.4 Link Purpose)
- **Defect:** Screen reader users navigating by interactive controls hear `'Ver todas'` without context that it opens all recent occurrences.
- **Code Fix:** Add an optional `semanticActionLabel` parameter to `_SectionHeader` and wrap the `TextButton` content in `Semantics(label: semanticActionLabel ?? actionLabel, excludeSemantics: true, child: ...)`.

### 10. Hero headline lacks `Semantics(header: true)` and bottom bar `InkWell`s lack explicit focus highlight styling
- **File:** [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L561-L570), [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L217-L244), [`citizen_shell.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/citizen_shell.dart#L296-L344)
- **Category:** Semantics & Screen Readers / Focus & Keyboard Navigation (WCAG 2.4.7 Focus Visible)
- **Defect:**
  - The hero headline `'Juntos por uma\nItaperuna melhor!'` is visually a prominent heading (`headlineMedium`) but is not marked with `Semantics(header: true)`.
  - Unlike `AppPressable` (which renders a 2.2px `primary` focus border), `_BottomNavSlot` and the center `+` button use `InkWell` without an explicit `focusColor` or focus border, making hardware keyboard focus less visible.
- **Code Fix:** Wrap the hero headline `Text` in `Semantics(header: true, child: ...)` and set `focusColor: primary.withValues(alpha: 0.16)` (or wrap with `FocusableActionDetector` focus border) on the bottom bar `InkWell`s.
