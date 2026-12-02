# Accessibility (a11y) Audit Report — `NotificationsScreen`

- **Target:** [`notifications_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/notifications_screen.dart) (`NotificationsScreen`)
- **Sub-widgets & Theme Inspected:**
  - [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
  - [`app_card.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [`app_state_views.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart) (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
  - [`zela_brand.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/zela_brand.dart#L572-L600) (`CristoEmblemIllustration`)
  - [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart), [`app_brand_tokens.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart), [`app_typography.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
  - [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart)

---

## Executive Summary

| Severity | Count |
| --- | :---: |
| Critical | 0 |
| High | 3 |
| Medium | 1 |
| Low | 1 |

`NotificationsScreen` benefits from accessible shared primitives (`AppPressable`, `AppSkeletonList`, `AppEmptyState`, `AppErrorView`, and high-contrast `AppBrandTokens` in both Light and Dark themes). However, **3 High**, **1 Medium**, and **1 Low** accessibility defects were found—primarily around omitted semantics on notification cards, `AppBar` text-scaling overflow risk at `2.0x`, color-only unread indicators, and missing automated accessibility test coverage.

---

## Findings by Severity

### Critical

_No critical findings._

---

### High

#### 1. Screen reader omits unread/read status and notification timestamp
- **Category:** 1. Semantics and screen readers
- **Location:** [`notifications_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/notifications_screen.dart#L77-L80) (also lines 129–137, 146–152) and [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L17)
- **Defect:** `AppPressable` defaults `excludeChildSemantics` to `true`, excluding all descendant `Text` widgets from the semantics tree and exposing only `semanticLabel`. Currently `semanticLabel: '${item.title}. ${item.body}'` omits:
  1. Whether the notification is unread or read (`item.isRead`), which is only shown visually via `civicTint` background, `civicBorder`, icon styling, and an `8x8` dot.
  2. The formatted timestamp (`AppFormatters.dateTime(item.createdAt)`).
- **Concrete Fix:**
```dart
// notifications_screen.dart (inside itemBuilder)
final statusLabel = item.isRead ? 'Lida' : 'Não lida';
final formattedDate = AppFormatters.dateTime(item.createdAt);

return AppPressable(
  key: ValueKey(item.id),
  semanticLabel: '$statusLabel. ${item.title}. ${item.body}. $formattedDate',
  onTap: () async {
    ...
```

#### 2. `AppBar` action button (`"Marcar lidas"`) risks title truncation and vertical clipping at `2.0x` text scale
- **Category:** 4. Text scaling
- **Location:** [`notifications_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/notifications_screen.dart#L25-L49)
- **Defect:** When `unreadList.isNotEmpty`, `AppBar` places `title: const Text('Central de notificações')` and `TextButton.icon(..., label: const Text('Marcar lidas'))` on the same horizontal row inside a default `56dp` toolbar. At `2.0x` system text scaling on a `390dp` mobile viewport, `'Marcar lidas'` (`14px * 2.0 = 28px`) consumes most of the available width, severely truncating `'Central de notificações'` (`17px * 2.0 = 34px`) and risking vertical clipping inside the fixed-height `AppBar`.
- **Concrete Fix:** Use an `IconButton` with an explicit `tooltip` in `AppBar.actions` (preserving a `>= 48x48dp` hit target and leaving room for the title), or move `"Marcar todas como lidas"` into a wrapping header row inside the scrollable body:
```dart
appBar: AppBar(
  title: const Text('Central de notificações'),
  actions: [
    if (unreadList.isNotEmpty)
      IconButton(
        tooltip: 'Marcar todas como lidas',
        icon: const Icon(LucideIcons.checkCheck),
        onPressed: () async {
          final repo = ref.read(zelaRepositoryProvider);
          for (final n in unreadList) {
            await repo.markNotificationRead(n.id);
          }
          if (!context.mounted) return;
          await HapticFeedback.selectionClick();
          ref.read(dataRevisionProvider.notifier).bump();
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Todas as notificações marcadas como lidas.'),
            ),
          );
        },
      ),
  ],
),
```

#### 3. Missing automated accessibility test coverage for `NotificationsScreen`
- **Category:** 6. Automated accessibility testing
- **Location:** [`widget_test.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L133-L186)
- **Defect:** `widget_test.dart` runs `_verifyScreen` (`textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline` in Light & Dark modes, plus `1.3x` and `2.0x` text scaling) for six other screens, but `NotificationsScreen` is not covered by any automated widget or accessibility test.
- **Concrete Fix:** Add a `testWidgets` case in `01_APLICATIVO_CIDADAO/test/widget_test.dart` (with provider overrides for populated unread/read items, empty state, and error state):
```dart
testWidgets('Visual & A11y Gate: Central de Notificações', (tester) async {
  await _verifyScreen(
    tester: tester,
    name: 'citizen_notifications',
    captureGoldens: false,
    builder: () => const NotificationsScreen(),
  );
});
```
*(Ensure `notificationsProvider` is overridden or seeded so populated, empty, and error states are exercised against all four `meetsGuideline(...)` checks.)*

---

### Medium

#### 4. Unread vs. read state relies solely on color differences (WCAG 1.4.1)
- **Category:** 3. Visual and color contrast
- **Location:** [`notifications_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/notifications_screen.dart#L90-L139)
- **Defect:** Unread notifications are differentiated from read ones only by color (`civicTint` vs. `surfaceElevated`, `civicBorder` vs. `borderSubtle`, `primary`/`primarySoft` vs. `textMuted`/`surfaceMuted`, and an `8x8` `primary` circle dot). Both states use the same `titleSmall` font weight (`FontWeight.w600`) and the same `LucideIcons.bell` icon, making the distinction difficult for colorblind users or in grayscale/high-contrast modes.
- **Concrete Fix:** Add a non-color visual cue such as a `"Nova"` badge/tag or bolder title weight (`FontWeight.w700` for unread vs. `FontWeight.w500` for read) alongside a distinct icon:
```dart
// Inside Row for item.title:
Expanded(
  child: Text(
    item.title,
    style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w700,
        ),
  ),
),
if (!item.isRead)
  Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: tokens.primarySoft,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      'Nova',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: primary,
            fontWeight: FontWeight.w700,
          ),
    ),
  ),
```

---

### Low

#### 5. Terse `"Marcar lidas"` action label
- **Category:** 1. Semantics and screen readers
- **Location:** [`notifications_screen.dart`](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/notifications/presentation/notifications_screen.dart#L29-L47)
- **Defect:** The label `'Marcar lidas'` is terse and does not communicate how many notifications will be affected.
- **Concrete Fix:** If keeping a button or switching to `IconButton` (per Finding #2), provide a descriptive tooltip/semantic label such as `'Marcar todas as ${unreadList.length} notificações como lidas'` (or `'Marcar todas como lidas'`).

---

## Category Compliance Checklist

| Category | Status | Notes |
| --- | --- | --- |
| 1. Semantics & screen readers | Partial | `AppSkeletonList` (`liveRegion: true`), `AppEmptyState`, and `AppErrorView` are well-structured; notification cards omit read/unread state and timestamp (Finding #1). |
| 2. Tap targets | Pass | `AppPressable` enforces `minWidth: 48, minHeight: 48`; `AppTheme.textButtonTheme` and `filledButtonTheme` enforce `>= 48x48dp`. |
| 3. Visual & color contrast | Partial | All text/icon combinations on `civicTint`, `surfaceElevated`, `primarySoft`, and `surfaceMuted` pass WCAG AA `>= 4.5:1` in Light and Dark modes; unread state relies on color alone (Finding #4). |
| 4. Text scaling | Partial | List item `title`, `body`, and `createdAt` wrap cleanly inside `Expanded(child: Column(...))`; `AppBar` title + `'Marcar lidas'` button risk truncation/clipping at `2.0x` (Finding #2). |
| 5. Focus & keyboard navigation | Pass | `AppPressable` uses `FocusableActionDetector` (`Enter`/`Space`) with a `2.2px` focus border; `AppTheme` defines focus borders for `TextButton` and `FilledButton`. |
| 6. Automated a11y testing | Fail | `NotificationsScreen` is missing from `widget_test.dart` (Finding #3). |
