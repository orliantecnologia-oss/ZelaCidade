# Accessibility (a11y) Audit Report — `FieldHomeScreen`

- **Target:** [`field_home_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_home_screen.dart) (`FieldHomeScreen`)
- **Sub-widgets & Theme Inspected:**
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [`app_status_filter_bar.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_status_filter_bar.dart) (`AppStatusFilterBar`)
  - [`app_badges.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart) (`PriorityBadge`, `WorkOrderStatusBadge`)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart) (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
  - [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart) (`AppColors`, `AppBrandTokens`)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart) (`AppTheme`)
  - [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart) (`AppTypography`)
- **Automated Test File Inspected:** [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart)

---

## Summary by Severity

| Severity | Count |
| --- | ---: |
| Critical | 0 |
| High | 1 |
| Medium | 5 |
| Low | 2 |

---

## Findings

### High

#### 1. Work Order cards hide priority, status, address, checklist, SLA, and sync state from screen readers
- **File:** [`field_home_screen.dart:368-478`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_home_screen.dart#L368-L478) (and [`app_pressable.dart:17,71-73`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L17))
- **Category:** Semantics and screen readers (WCAG 1.3.1, 4.1.2)
- **Defect:** `AppPressable` defaults to `excludeChildSemantics: true`, wrapping its entire child subtree in `ExcludeSemantics`. Because `FieldHomeScreen` passes only `'Ordem de serviço ${wo.osNumber}: ${wo.title}'` as `semanticLabel`, screen readers (TalkBack / VoiceOver) completely ignore the card's `PriorityBadge`, `WorkOrderStatusBadge`, address/neighborhood, checklist/evidence counts, SLA deadline / overdue warning, and `wo.pendingSync` indicator.
- **Code Fix:** Include all key card metadata in `semanticLabel` (or set `excludeChildSemantics: false` with `ExcludeSemantics` on decorative icons):

```dart
final completedSteps = wo.checklist.where((c) => c.completed).length;
final slaSummary = wo.isOverdue
    ? 'SLA interno vencido'
    : 'Prazo ${AppFormatters.dateTime(wo.slaDueAt)}';
final syncSummary = wo.pendingSync ? ', sincronização pendente' : '';

AppPressable(
  key: ValueKey(wo.id),
  semanticLabel:
      'Ordem de serviço ${wo.osNumber}: ${wo.title}. '
      'Prioridade ${wo.priority.label}. '
      'Status ${wo.status.label}. '
      '${wo.normalizedAddress}, ${wo.neighborhoodName}. '
      'Checklist $completedSteps de ${wo.checklist.length}, '
      '${wo.evidences.length} evidências. '
      '$slaSummary$syncSummary',
  onTap: () => context.push('/work-orders/${wo.id}'),
  child: AppCard(
    ...
  ),
)
```

---

### Medium

#### 2. `_KpiMiniCard` exposes numeric value and label as separate unassociated semantic nodes
- **File:** [`field_home_screen.dart:509-544`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_home_screen.dart#L509-L544)
- **Category:** Semantics and screen readers (WCAG 1.3.1)
- **Defect:** `_KpiMiniCard` renders two independent `Text` widgets inside a `Column` without `MergeSemantics`. Screen readers focus the number (e.g., `"5"`) and the label (`"Atribuídas"`) separately instead of announcing them together.
- **Code Fix:** Wrap the `Column` in `MergeSemantics`:

```dart
@override
Widget build(BuildContext context) {
  return MergeSemantics(
    child: AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppFormatters.integer(value),
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.tabular
                .copyWith(color: color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    ),
  );
}
```

#### 3. Offline / pending-sync status banner lacks a live region
- **File:** [`field_home_screen.dart:122-162`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_home_screen.dart#L122-L162)
- **Category:** Semantics and screen readers (WCAG 4.1.3 Status Messages)
- **Defect:** When the user toggles offline mode (`SwitchListTile`) or when `pendingSync` changes, the status banner appears or updates its message without `Semantics(container: true, liveRegion: true, ...)`. Screen reader users are not automatically informed of the status change.
- **Code Fix:** Wrap the banner `Text` in a live region `Semantics` widget:

```dart
Expanded(
  child: Semantics(
    container: true,
    liveRegion: true,
    child: Text(
      isOffline
          ? 'Modo offline ativo — atualizações aguardam rede ($pendingSync pendente(s)).'
          : '$pendingSync atualização(ões) pendente(s) de confirmação do servidor.',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: tokens.textPrimary,
          ),
    ),
  ),
),
```

#### 4. SLA / deadline text truncates with `maxLines: 1` under large text scaling
- **File:** [`field_home_screen.dart:439-458`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_home_screen.dart#L439-L458)
- **Category:** Text scaling (WCAG 1.4.4 Resize Text)
- **Defect:** `maxLines: 1` combined with `overflow: TextOverflow.ellipsis` clips the SLA date/time or `'SLA interno vencido'` message when the system text scale factor is increased (e.g., 1.5x–2.0x).
- **Code Fix:** Allow wrapping to 2 lines (or remove `maxLines: 1`):

```dart
Expanded(
  child: Text(
    wo.isOverdue
        ? 'SLA interno vencido'
        : 'Prazo: ${AppFormatters.dateTime(wo.slaDueAt)}',
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(context)
        .textTheme
        .labelSmall
        ?.tabular
        .copyWith(
          color: wo.isOverdue ? tokens.danger : tokens.textMuted,
        ),
  ),
),
```

#### 5. `AppBar` two-line `title` `Column` risks vertical clipping at 200% text scale
- **File:** [`field_home_screen.dart:84-94`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_home_screen.dart#L84-L94)
- **Category:** Text scaling (WCAG 1.4.4 Resize Text)
- **Defect:** `AppBar` uses the default `toolbarHeight` (`56.0` dp). With `textScale = 2.0`, `titleLarge` (`17sp * 2`) + `bodySmall` (`12.5sp * 2`) exceeds `56dp`, causing the team name (`session?.fullName`) to clip vertically on high text-scale settings.
- **Code Fix:** Scale `toolbarHeight` with `MediaQuery.textScalerOf(context)` (and merge the title semantics):

```dart
final textScale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 2.0);
...
appBar: AppBar(
  toolbarHeight: kToolbarHeight + (textScale > 1.2 ? 20 * (textScale - 1.0) : 0),
  title: MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Ordens de serviço'),
        Text(
          session?.fullName ?? 'Equipe Tapa-Buraco e Drenagem Alfa',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  ),
  ...
```

#### 6. Three-column `_KpiMiniCard` row squeezes labels at 200% text scale on narrow viewports
- **File:** [`field_home_screen.dart:234-260`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_home_screen.dart#L234-L260)
- **Category:** Text scaling (WCAG 1.4.4 Resize Text)
- **Defect:** Dividing a 360–390dp mobile viewport into three equal `Expanded` columns leaves ~90dp of inner text width per card. At 2.0x text scale, labels like `'Atribuídas'` and `'Atrasadas'` wrap mid-word, degrading readability.
- **Code Fix:** Switch to a wrapping/stacked layout when `textScale >= 1.5` or `constraints.maxWidth < 360`:

```dart
LayoutBuilder(
  builder: (context, constraints) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackKpis = textScale >= 1.5 || constraints.maxWidth < 340;
    final cards = [
      _KpiMiniCard(label: 'Atribuídas', value: active.length, color: primary),
      _KpiMiniCard(label: 'Urgentes', value: urgent.length, color: tokens.warning),
      _KpiMiniCard(label: 'Atrasadas', value: overdue.length, color: tokens.danger),
    ];
    if (stackKpis) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            cards[i],
          ],
        ],
      );
    }
    return Row(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: cards[i]),
        ],
      ],
    );
  },
)
```

---

### Low

#### 7. `wo.pendingSync` icon lacks a visual tooltip
- **File:** [`field_home_screen.dart:459-466`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/lib/features/tasks/presentation/field_home_screen.dart#L459-L466)
- **Category:** Visual & color contrast / multi-signal clarity (WCAG 1.4.1)
- **Defect:** `Icon(LucideIcons.wifiOff, size: 14, color: tokens.warning)` has no `Tooltip` or accompanying text label, relying on a small icon + warning color alone for sighted users.
- **Code Fix:** Wrap with `Tooltip` (and include in the card's `semanticLabel` per Finding #1):

```dart
if (wo.pendingSync) ...[
  const SizedBox(width: 8),
  Tooltip(
    message: 'Sincronização pendente',
    child: Icon(
      LucideIcons.wifiOff,
      size: 14,
      color: tokens.warning,
    ),
  ),
],
```

#### 8. Automated accessibility test gaps for dark mode tap/label guidelines and conditional states
- **File:** [`widget_test.dart:73-90`](file:///C:/Users/SnyX/Desktop/ZelaCidade/02_AMBIENTE_OPERACIONAL_EQUIPES/test/widget_test.dart#L73-L90)
- **Category:** Automated accessibility testing
- **Defect:** `widget_test.dart` runs all four `meetsGuideline` checks (`textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`) for `FieldHomeScreen` in light mode, but in dark mode it only checks `textContrastGuideline`. Conditional states (offline/sync banner, `AppEmptyState`, `AppErrorView`) are also not covered by `meetsGuideline(...)`.
- **Code Fix:** Run all four guidelines in dark mode as well, and add a test case with `offlineModeProvider` overridden to `true` (and empty search query) to verify the banner and empty-state CTA:

```dart
await tester.pumpWidget(
  _buildFieldHarness(screen: entry.$2, theme: AppTheme.dark),
);
await tester.pump(const Duration(milliseconds: 300));
await tester.pump(const Duration(milliseconds: 300));
expect(tester.takeException(), isNull);
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
```

---

## Passed Checks Summary
- **Tap targets:** All interactive controls (`AppBar` `IconButton`s, `TextField` clear `IconButton`, `TextButton`, `SwitchListTile`, `AppStatusFilterBar` segments with `minSize: 48`, `AppPressable` cards with `minSize: 48`, `AppEmptyState` `FilledButton`) meet `>= 48x48dp` guidelines.
- **Color contrast:** Token pairs in `AppColors` / `AppBrandTokens` (`textPrimary`, `textSecondary`, `textMuted`, `primary`, `warning`, `danger` on `surfaceElevated`, `canvas`, `warningBg`, and `infoBg`) pass WCAG AA (>= 4.5:1) in both light and dark themes, and `meetsGuideline(textContrastGuideline)` passes in `widget_test.dart`.
- **Focus & keyboard navigation:** All interactive elements use native focusable widgets or `AppPressable` (`FocusableActionDetector` with `Enter`/`Space` activation and a `2.2px` focus ring) in logical top-to-bottom order.
