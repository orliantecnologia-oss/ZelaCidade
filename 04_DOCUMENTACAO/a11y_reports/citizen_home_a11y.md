# Accessibility (a11y) Audit Report — Citizen Home (`HomeScreen`) & `zela_core` Shared Foundations

**Target Scope:**
- [home_screen.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart) (`HomeScreen`, `_QuickShortcutsStrip`, `_SectionHeader`, `_PublicOccurrenceTile`)
- Directly rendered core widgets in `packages/zela_core/lib/src/widgets/`:
  - [app_pressable.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart) (`AppPressable`)
  - [app_badges.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart) (`InstitutionalBanner`, `OccurrenceStatusBadge`, `_TonalBadge`)
  - [app_card.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_card.dart) (`AppCard`)
  - [app_state_views.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart) (`AppSkeletonList`, `AppEmptyState`, `AppErrorView`)
- Theme, typography, scaling & test references:
  - [app_brand_tokens.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart)
  - [app_theme.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart)
  - [app_typography.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_typography.dart)
  - [formatters.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/utils/formatters.dart)
  - [itaperuna_seed.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/data/itaperuna_seed.dart) (category color definitions)
  - [widget_test.dart](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart) & goldens (`citizen_home_light.png`, `citizen_home_dark.png`, `citizen_home_scale130.png`)

**Date:** 2026-12-01  
**Severity Breakdown:** **2 Critical** · **4 High** · **6 Medium** · **4 Low**

---

## Executive Summary & Category Scorecard

| # | Audit Category | Status | Summary |
|---:|---|---|---|
| 1 | **Semantics & Screen Readers** | Defects Found (Critical / Medium / Low) | `AppPressable` duplicates child text labels; notification badge is not excluded from semantics; missing `header` traits and `liveRegion` error/loading announcements; category icon lacks label. |
| 2 | **Tap Targets** | Pass (with caveat) | Standard buttons, `IconButton`s, `TextButton`s (`48x48` minimum in `AppTheme`), `FilledButton`s (`50–52dp` height), and `AppPressable` (`minSize: 48`) meet Android 48×48dp & iOS 44×44dp targets. |
| 3 | **Visual & Color Contrast** | Defects Found (High / Medium / Low) | Dark Mode unread notification badge (`#FFFFFF` on `#F87171`) fails at **2.77:1**; category icon chips fail **3.0:1** non-text contrast in Light (`2.81:1`, `2.89:1`) and Dark (`2.54:1`); Dark Hero CTA button border is **2.54:1**; `InputDecoration` borders are **1.23:1–1.44:1**. Multi-signal status badges (`OccurrenceStatusBadge`) pass (`4.84:1–8.97:1`). |
| 4 | **Text Scaling** | Defects Found (High / Medium / Low) | `_QuickShortcutsStrip` uses hardcoded `SizedBox(height: 54)`; `applySafeTextScaler` caps scale at `1.35x` (below WCAG 200%); header city text lacks `Flexible`; status badge can crush protocol text at high scale. |
| 5 | **Focus & Keyboard Navigation** | Defects Found (Critical / Medium / Low) | `AppPressable` uses raw `GestureDetector` with no `FocusableActionDetector`/`FocusNode`, no keyboard activation (`Enter`/`Space`), and no visible focus indicator—making shortcuts, announcement card, and occurrence cards unreachable via keyboard/switch access. |
| 6 | **Automated Accessibility Testing** | Gaps Found (High) | `widget_test.dart` omits `iOSTapTargetGuideline`, skips tap-target/label checks in Dark & 1.3x modes, never scrolls below the fold (missing `_PublicOccurrenceTile`s), and never tests `AppEmptyState`, `AppErrorView`, `AppSkeletonList`, or `_openProtocolSearch`. |

> **Observed Test Execution:** Running `flutter test test/widget_test.dart --plain-name "Início do Cidadão"` passed (`+1`), though `GoogleFonts.config.allowRuntimeFetching = false` without bundled font assets caused `PlusJakartaSans` to fail loading and fall back to the square-block Ahem test font in all three golden PNGs (`citizen_home_light.png`, `citizen_home_dark.png`, `citizen_home_scale130.png`).

---

## Critical Severity

### [C-1] `AppPressable` is completely unreachable and un-activatable via keyboard / Switch Access
- **Category:** 5. Focus & Keyboard Navigation (WCAG 2.1.1 Keyboard, 2.4.7 Focus Visible)
- **Location:** [app_pressable.dart:38-74](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L38-L74), affecting [home_screen.dart:241](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L241), [home_screen.dart:560](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L560), and [home_screen.dart:649](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L649)
- **Defect:** `AppPressable` wraps a bare `GestureDetector` inside `Semantics(button: true)` without `Focus`, `FocusableActionDetector`, `FocusNode`, keyboard shortcuts (`ActivateIntent`/`ButtonActivateIntent` for `Enter`/`Space`), or a visible focus outline. As a result, hardware keyboard (`Tab`/`Shift+Tab`/`Enter`/`Space`) and Android Switch Access users skip every quick shortcut (`Minhas solicitações`, `Mapa da cidade`, `Acompanhar protocolo`, `Central de ajuda`), the featured announcement card, and every `_PublicOccurrenceTile` on `HomeScreen`.
- **Concrete Fix:** Use `FocusableActionDetector` (supporting an optional external `FocusNode` and `autofocus`, keyboard activation, and an explicit focus ring when focused):

```dart
// packages/zela_core/lib/src/widgets/app_pressable.dart
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.onTap,
    required this.semanticLabel,
    required this.child,
    this.haptic = true,
    this.enabled = true,
    this.borderRadius = 12,
    this.minSize = 48,
    this.excludeChildSemantics = true,
    this.focusNode,
    this.autofocus = false,
  });

  final VoidCallback? onTap;
  final String semanticLabel;
  final Widget child;
  final bool haptic;
  final bool enabled;
  final double borderRadius;
  final double minSize;
  final bool excludeChildSemantics;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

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
      excludeSemantics: widget.excludeChildSemantics,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.minSize,
          minHeight: widget.minSize,
        ),
        child: FocusableActionDetector(
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          enabled: isInteractive,
          onShowFocusHighlight: (focused) {
            if (_focused != focused) setState(() => _focused = focused);
          },
          shortcuts: const <ShortcutActivator, Intent>{
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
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
            child: AnimatedScale(
              scale: (_pressed && !reduceMotion) ? 0.97 : 1.0,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  border: _focused
                      ? Border.all(color: focusColor, width: 2.5)
                      : null,
                ),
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

### [C-2] `AppPressable` merges `Semantics.label` with descendant `Text` nodes, causing duplicated & verbose screen-reader announcements
- **Category:** 1. Semantics & Screen Readers (WCAG 1.3.1, 4.1.2)
- **Location:** [app_pressable.dart:43-47](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_pressable.dart#L43-L47), [home_screen.dart:241-294](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L241-L294), [home_screen.dart:560-586](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L560-L586), and [home_screen.dart:649-726](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L649-L726)
- **Defect:** `AppPressable` applies `Semantics(button: true, label: widget.semanticLabel)` without `excludeSemantics: true`. In Flutter, `Semantics.label` concatenates with every descendant `Text` node in the subtree:
  - **Quick shortcuts (`:560`):** Announces `"Minhas solicitações\nMinhas solicitações"` (every label read twice).
  - **Announcement card (`:241-294`):** Announces `"Abrir comunicado: <title>\n<originLabel>\n<title>\n<body>"` (`top.title` read twice).
  - **Occurrence tile (`:649-726`):** Announces `"<title>. Status: <status>. Toque para abrir.\n<protocol>\n<status>\n<title>\n<neighborhood> • <date>\n<count> apoio(s)"` — repeating both `title` and `status`, appending a redundant `"Toque para abrir."` phrase when `button: true` is already set, and omitting `category.name`.
- **Concrete Fix:** With `excludeChildSemantics: true` in `AppPressable` (see `[C-1]`), supply concise, complete, non-redundant labels at the composite card call sites in `home_screen.dart`:

```dart
// 01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart (Announcement card ~L241)
return AppPressable(
  semanticLabel: 'Comunicado de ${top.originLabel}: ${top.title}. ${top.body}',
  borderRadius: tokens.cardRadius,
  onTap: () => context.push('/announcements'),
  child: AppCard(
    // ...
  ),
);

// 01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart (_PublicOccurrenceTile ~L649)
final neighborhoodName = neighborhood?.name.orPlaceholder('Itaperuna');
final formattedDate = AppFormatters.dateTime(occurrence.createdAt);
final categoryPrefix = category != null ? '${category.name}, ' : '';

return AppPressable(
  semanticLabel:
      '$categoryPrefix${occurrence.title}. '
      'Protocolo ${occurrence.protocol}. '
      'Status: ${occurrence.status.label}. '
      '$neighborhoodName, $formattedDate. '
      '${AppFormatters.integer(occurrence.supportCount)} apoio(s).',
  borderRadius: tokens.cardRadius,
  onTap: onTap,
  child: AppCard(
    // ...
  ),
);
```

---

## High Severity

### [H-1] Unread notification counter badge fails Dark Mode contrast (`2.77:1`) and creates a duplicate unlabeled semantics node
- **Category:** 3. Visual & Color Contrast (WCAG 1.4.3) & 1. Semantics & Screen Readers (WCAG 4.1.2)
- **Location:** [home_screen.dart:408-444](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L408-L444) and [app_brand_tokens.dart:51-53](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart#L51-L53)
- **Defect:**
  1. **Dark Mode Contrast:** The badge container uses `color: tokens.danger` (`AppColors.dangerDark` = `#F87171` in Dark Mode) with hardcoded `color: Colors.white` (`#FFFFFF`) text at `fontSize: 10`. Calculated WCAG contrast ratio of `#FFFFFF` on `#F87171` is **2.77:1** (fails 4.5:1 AA normal text and even 3.0:1 large text). `AppTheme.dark` defines `colorScheme.onError = AppColors.darkCanvas` (`#0B0F17`), which yields **6.93:1** on `#F87171`, yet `home_screen.dart:436` bypasses it.
  2. **Duplicate Semantics:** `IgnorePointer` (`:423`) blocks pointer events only; it does **not** exclude `Text(AppFormatters.integer(unreadNotifications))` from the accessibility tree. Because `IconButton.tooltip` (`:412`) already announces `'Notificações ($unreadNotifications não lidas)'`, screen readers encounter a second standalone unlabeled numeric node (`"2"`).
- **Concrete Fix:**

```dart
// 01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart (~L408-444)
final colorScheme = Theme.of(context).colorScheme;
final unreadLabel = unreadNotifications == 1
    ? '1 não lida'
    : '$unreadNotifications não lidas';

return Stack(
  clipBehavior: Clip.none,
  children: [
    IconButton(
      tooltip: unreadNotifications > 0
          ? 'Notificações ($unreadLabel)'
          : 'Notificações',
      onPressed: () {
        HapticFeedback.lightImpact();
        context.push('/notifications');
      },
      icon: const Icon(LucideIcons.bell),
    ),
    if (unreadNotifications > 0)
      Positioned(
        right: 4,
        top: 4,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.error,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                AppFormatters.integer(unreadNotifications),
                style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
                      color: colorScheme.onError,
                    ),
              ),
            ),
          ),
        ),
      ),
  ],
);
```

---

### [H-2] Category icon chips in `_PublicOccurrenceTile` fail WCAG 1.4.11 Non-text Contrast (`< 3.0:1`) and omit semantic labels
- **Category:** 3. Visual & Color Contrast (WCAG 1.4.11) & 1. Semantics & Screen Readers (WCAG 1.1.1)
- **Location:** [home_screen.dart:659-672](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L659-L672) and [itaperuna_seed.dart:254, 306, 352, 398, 444, 484, 530, 576](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/data/itaperuna_seed.dart#L254-L576)
- **Defect:** `_PublicOccurrenceTile` communicates the occurrence category solely via `Icon(category.iconData, color: category.color)` on `category.color.withValues(alpha: 0.12)` over card surface (`#FFFFFF` Light / `#131A2A` Dark), with no visible text label and no `semanticLabel`. Calculated WCAG contrast ratios against the 12% tinted background:
  - **Light Mode (`#FFFFFF` surface):**
    - `cat-iluminacao` (`#D97706` on `#FAEFE1`): **2.81:1** *(FAIL < 3.0:1)*
    - `cat-arvores` (`#16A34A` on `#E3F4E9`): **2.89:1** *(FAIL < 3.0:1)*
    - `cat-sinalizacao` (`#EA580C` on `#FCEBE2`): **3.07:1** · `cat-limpeza` (`#059669`): **3.25:1** · `cat-pracas` (`#0D9488`): **3.25:1** · `cat-drenagem` (`#0284C7`): **3.51:1** · `cat-vias` (`#2563EB`): **4.37:1** · `cat-patrimonio` (`#4F46E5`): **5.26:1**
  - **Dark Mode (`#131A2A` surface):**
    - `cat-patrimonio` (`#4F46E5` on `#1A1F40`): **2.54:1** *(FAIL < 3.0:1)*
    - `cat-vias` (`#2563EB` on `#152341`): **3.01:1** *(borderline)*
- **Concrete Fix:** Compute a brightness-aware foreground color guaranteeing >= 4.5:1 against the tinted pill background, and include `category.name` in semantics (as shown in `[C-2]` and with `semanticLabel` if rendered independently):

```dart
// Helper for theme-adaptive icon contrast on tinted badges
Color _accessibleCategoryForeground(Color base, Brightness brightness) {
  return brightness == Brightness.dark
      ? Color.lerp(base, Colors.white, 0.42)!
      : Color.lerp(base, Colors.black, 0.28)!;
}

// Inside _PublicOccurrenceTile (home_screen.dart ~L660)
final brightness = Theme.of(context).brightness;
final catFg = _accessibleCategoryForeground(category.color, brightness);
Container(
  padding: const EdgeInsets.all(6),
  decoration: BoxDecoration(
    color: category.color.withValues(alpha: brightness == Brightness.dark ? 0.20 : 0.12),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Icon(
    category.iconData,
    size: 16,
    color: catFg,
    semanticLabel: category.name,
  ),
),
```

---

### [H-3] `_QuickShortcutsStrip` uses a fixed `SizedBox(height: 54)` around scalable text
- **Category:** 4. Text Scaling (WCAG 1.4.4 Resize Text)
- **Location:** [home_screen.dart:551-589](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L551-L589) (also observed in `test/goldens/citizen_home_scale130.png`)
- **Defect:** `SizedBox(height: 54)` locks the vertical height of `_QuickShortcutsStrip` to `54dp`. Inside each pill, `labelLarge` (`14sp`, `height: 1.25`) + `EdgeInsets.symmetric(vertical: 10)` (`20dp`) + `2dp` border already approaches `46dp` at `1.35x` scale. When rendered without the `1.35x` clamp (e.g., standalone tests or if `maxScaleFactor` is raised to `2.0x` for WCAG 1.4.4), text height reaches `14 * 2.0 * 1.25 + 22 = 57dp > 54dp`, causing vertical clipping/overflow. Additionally, at `1.3x` (`citizen_home_scale130.png`), `"Minhas solicitações"` consumes almost the entire `390dp` screen width, pushing the remaining shortcuts off-screen under the right `ShaderMask` fade.
- **Concrete Fix:** Replace the fixed-height horizontal `ListView` with either an unconstrained `SingleChildScrollView(scrollDirection: Axis.horizontal)` + `IntrinsicHeight(child: Row(...))` or a responsive `Wrap` when text scaling is `>= 1.3x`:

```dart
// 01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart (~L551)
final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
if (textScale >= 1.3) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final item in items) _buildShortcutPill(context, item),
      ],
    ),
  );
}

return ShaderMask(
  // ... existing gradient
  child: SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: IntrinsicHeight(
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            _buildShortcutPill(context, items[i]),
          ],
        ],
      ),
    ),
  ),
);
```

---

### [H-4] Automated accessibility test suite lacks `iOSTapTargetGuideline`, Dark/1.3x checks, below-the-fold coverage, and state coverage
- **Category:** 6. Automated Accessibility Testing
- **Location:** [widget_test.dart:44-111](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L44-L111) and [widget_test.dart:135-141](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/test/widget_test.dart#L135-L141)
- **Defect:**
  1. `iOSTapTargetGuideline` is never verified (only `androidTapTargetGuideline` is checked, and only in Light Mode).
  2. Dark Mode (`:75-88`) omits `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline`.
  3. Font Scale `1.3x` (`:91-107`) runs none of the four `meetsGuideline(...)` assertions.
  4. `HomeScreen` is only evaluated at scroll offset `0` in a `390x844` frame (`citizen_home_light.png` cuts off right at the `'Ocorrências públicas recentes'` header), leaving all `_PublicOccurrenceTile` cards below the fold unverified.
  5. `AppSkeletonList`, `AppEmptyState`, `AppErrorView`, `_openProtocolSearch` bottom sheet, and keyboard traversal (`Tab` / `Enter`) have zero automated accessibility coverage. (Also, `GoogleFonts` fallback to Ahem test squares reduces fidelity of pixel-based contrast and text-wrapping assertions.)
- **Concrete Fix:**

```dart
// 01_APLICATIVO_CIDADAO/test/widget_test.dart — extend _verifyScreen & add state/keyboard tests
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

// Run the same 4 guidelines on Dark Mode & 1.3x / 2.0x text scale, plus scroll coverage:
testWidgets('A11y Gate: HomeScreen scrolled, modal e estados (Empty/Error)', (tester) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.pumpWidget(
      _buildCitizenHarness(screen: const HomeScreen(), theme: AppTheme.dark),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // Verify AppEmptyState & AppErrorView
    await tester.pumpWidget(
      _buildCitizenHarness(
        theme: AppTheme.light,
        screen: Scaffold(
          body: AppErrorView(message: 'Falha de teste', onRetry: () {}),
        ),
      ),
    );
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  } finally {
    handle.dispose();
  }
});
```

---

## Medium Severity

### [M-1] Page greeting, section headers, and modal title lack semantic `header` traits
- **Category:** 1. Semantics & Screen Readers (WCAG 1.3.1, 2.4.10)
- **Location:** [home_screen.dart:51-54](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L51-L54), [home_screen.dart:393-396](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L393-L396), and [home_screen.dart:610-613](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L610-L613)
- **Defect:** `'Acompanhar protocolo'` (`:51`), `'Olá, $firstName'` (`:393`), and `_SectionHeader` titles (`:610` — `'Comunicados importantes'`, `'Ocorrências públicas recentes'`) do not specify `Semantics(header: true)`, preventing TalkBack/VoiceOver users from jumping across sections via heading navigation.
- **Concrete Fix:**

```dart
// In _SectionHeader (home_screen.dart ~L610), top greeting (~L393), and modal header (~L51):
Expanded(
  child: Semantics(
    header: true,
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleLarge,
    ),
  ),
),
```

---

### [M-2] Dynamic error and loading transitions lack `liveRegion: true` announcements
- **Category:** 1. Semantics & Screen Readers (WCAG 4.1.3 Status Messages)
- **Location:** [home_screen.dart:77-100](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L77-L100), [app_state_views.dart:19-55](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L19-L55), and [app_state_views.dart:198-262](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L198-L262)
- **Defect:**
  - In `_openProtocolSearch`, pressing `'Consultar andamento'` (`:88-104`) leaves focus on the `FilledButton` when `error = 'Protocolo não encontrado nesta cidade.'` appears on `TextField` above, so the failure is not announced automatically.
  - `AppErrorView` renders async provider failures without `liveRegion: true`.
  - `AppSkeletonList` wraps `Skeletonizer` in `ExcludeSemantics`, leaving no semantic status node during loading.
- **Concrete Fix:**

```dart
// packages/zela_core/lib/src/widgets/app_state_views.dart — AppErrorView (~L236)
Semantics(
  container: true,
  liveRegion: true,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('Não foi possível carregar', textAlign: TextAlign.center, ...),
      const SizedBox(height: 6),
      Text(message, textAlign: TextAlign.center, ...),
    ],
  ),
),

// AppSkeletonList (~L19)
return Semantics(
  container: true,
  label: 'Carregando conteúdo',
  child: ExcludeSemantics(
    child: Skeletonizer(...),
  ),
);
```

---

### [M-3] Dark Mode Hero CTA button boundary contrast is `2.54:1` due to hardcoded `Colors.white`
- **Category:** 3. Visual & Color Contrast (WCAG 1.4.11)
- **Location:** [home_screen.dart:454-496](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L454-L496)
- **Defect:** `_buildHeroReportCard` renders its container with `Theme.of(context).colorScheme.primary` (`#60A5FA` in Dark Mode), while the `FilledButton.icon` inside hardcodes `backgroundColor: Colors.white` (`#FFFFFF`) and `foregroundColor: AppColors.lightPrimary` (`#1E40AF`). In Dark Mode (`citizen_home_dark.png`), the white button boundary against `#60A5FA` achieves only **2.54:1** contrast (below WCAG 1.4.11's **3.0:1** UI component threshold).
- **Concrete Fix:** Use a dark-mode-consistent high-contrast surface (`colorScheme.onPrimary` `#0B0F17` or keep `AppColors.lightPrimary` `#1E40AF` for the hero card surface in both themes with white foreground/button):

```dart
// 01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart (~L454-496)
final isDark = Theme.of(context).brightness == Brightness.dark;
final colorScheme = Theme.of(context).colorScheme;
final buttonBg = isDark ? AppColors.darkCanvas : Colors.white;
final buttonFg = isDark ? AppColors.darkTextPrimary : AppColors.lightPrimary;

// ...
style: FilledButton.styleFrom(
  backgroundColor: buttonBg,
  foregroundColor: buttonFg,
  minimumSize: const Size.fromHeight(52),
),
```
*(In Dark Mode, `#0B0F17` on `#60A5FA` gives **7.54:1** button boundary contrast and `#F8FAFC` on `#0B0F17` gives **18.33:1** text contrast.)*

---

### [M-4] `InputDecorationTheme` border contrast (`1.23:1` Light / `1.44:1` Dark) fails WCAG 1.4.11 for `_openProtocolSearch` `TextField`
- **Category:** 3. Visual & Color Contrast (WCAG 1.4.11)
- **Location:** [app_theme.dart:130-158](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_theme.dart#L130-L158) and [app_brand_tokens.dart:11, 28](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart#L11-L28) (rendered in [home_screen.dart:61-86](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L61-L86))
- **Defect:** `InputDecorationTheme` sets `fillColor: tokens.surfaceElevated` (`#FFFFFF` Light / `#131A2A` Dark) — the same surface color as the bottom sheet/cards — and styles `enabledBorder` with `tokens.borderSubtle` (`#E2E8F0` Light / `0x1FFFFFFF` Dark). Border-to-background contrast is only **1.23:1** (Light) and **1.44:1** (Dark), failing WCAG 1.4.11's **3.0:1** minimum to visually distinguish interactive input boundaries.
- **Concrete Fix:** Add a dedicated `borderControl` token (e.g., `#64748B` in Light = **4.76:1** on `#FFFFFF`, `#64748B` or `#94A3B8` in Dark = **3.79:1** / **6.78:1** on `#131A2A`) and apply it to `InputDecorationTheme.border` and `enabledBorder`.

```dart
// packages/zela_core/lib/src/theme/app_theme.dart (~L139-146)
final controlBorderColor = isDark
    ? const Color(0xFF64748B) // 3.79:1 on #131A2A
    : const Color(0xFF64748B); // 4.76:1 on #FFFFFF
// Apply controlBorderColor in border and enabledBorder
```

---

### [M-5] Text scaling capped at `1.35x`, unconstrained city `Text`, and rigid status badge layout in `_PublicOccurrenceTile`
- **Category:** 4. Text Scaling (WCAG 1.4.4 Resize Text)
- **Location:** [formatters.dart:137-146](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/utils/formatters.dart#L137-L146), [home_screen.dart:376-391](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L376-L391), [home_screen.dart:657-688](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L657-L688), and [app_badges.dart:147-156](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_badges.dart#L147-L156)
- **Defect:**
  1. `applySafeTextScaler` clamps `TextScaler` to `[0.90, 1.35]`, preventing low-vision users from reaching WCAG 1.4.4's `2.0x` (200%) scale.
  2. In `_buildTopHeader` (`home_screen.dart:384`), `Text(muni?.displayCity ?? 'Itaperuna • RJ')` is directly inside a `Row` without `Flexible`/`Expanded`, risking horizontal `RenderFlex` overflow for long city names at large scales.
  3. In `_PublicOccurrenceTile` (`:657-688`), `OccurrenceStatusBadge` is not wrapped in `Flexible`, and `_TonalBadge` enforces `maxLines: 1, overflow: TextOverflow.ellipsis`. At high text scales with long status names (e.g., `'Encerrada sem execução'`), it can squeeze `Expanded(Text(occurrence.protocol))` or clip.
- **Concrete Fix:**

```dart
// home_screen.dart (~L384)
Flexible(
  child: Text(
    muni?.displayCity ?? 'Itaperuna • RJ',
    style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
  ),
),

// home_screen.dart (~L657-688) — allow header row items to wrap cleanly at large scales
Wrap(
  spacing: 8,
  runSpacing: 6,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    if (category != null) ...,
    Text(occurrence.protocol, ...),
    OccurrenceStatusBadge(status: occurrence.status, compact: true),
  ],
),
```
*(After replacing fixed heights like `SizedBox(height: 54)` in `[H-3]`, raise `applySafeTextScaler`'s `maxScaleFactor` in `formatters.dart` from `1.35` to `2.0`.)*

---

### [M-6] `_QuickShortcutsStrip` lacks `FocusTraversalGroup` and `ShaderMask` obscures right-edge focus
- **Category:** 5. Focus & Keyboard Navigation (WCAG 2.4.3 Focus Order, 2.4.7 Focus Visible)
- **Location:** [home_screen.dart:538-590](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L538-L590)
- **Defect:** The horizontal shortcut strip has no `FocusTraversalGroup` to guarantee strict left-to-right traversal across items before moving down the page. Moreover, `ShaderMask` (`stops: [0.0, 0.9, 0.96, 1.0]`) fades out the rightmost 10% of the viewport, partially hiding off-screen items brought into view by keyboard focus unless centered.
- **Concrete Fix:** Wrap `_QuickShortcutsStrip` in `FocusTraversalGroup(policy: ReadingOrderTraversalPolicy(), ...)` and remove or reduce `ShaderMask` fade when focused / scroll with `Scrollable.ensureVisible(context, alignment: 0.5)`.

---

## Low Severity

### [L-1] Active city label lacks contextual semantics and decorative graphics lack explicit `ExcludeSemantics`
- **Category:** 1. Semantics & Screen Readers
- **Location:** [home_screen.dart:376-391](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L376-L391), [app_state_views.dart:89-115](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L89-L115), and [app_state_views.dart:222-234](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/widgets/app_state_views.dart#L222-L234)
- **Defect:** `LucideIcons.mapPin` + city name reads only `"Itaperuna • RJ"` without stating `"Cidade ativa"`. Decorative illustrations in `AppEmptyState` and `AppErrorView` omit explicit `ExcludeSemantics`.
- **Concrete Fix:**

```dart
// home_screen.dart (~L376)
Semantics(
  label: 'Cidade ativa: ${muni?.displayCity ?? 'Itaperuna • RJ'}',
  excludeSemantics: true,
  child: Row(
    children: [
      Icon(LucideIcons.mapPin, size: 15, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 6),
      Flexible(child: Text(muni?.displayCity ?? 'Itaperuna • RJ', ...)),
    ],
  ),
)
```
Wrap the `SizedBox(width: 132, height: 132, ...)` in `AppEmptyState` and warning icon `Container` in `AppErrorView` with `ExcludeSemantics`.

---

### [L-2] `lightTextMuted` (`#64748B`) dips slightly below `4.5:1` on tinted surfaces; badge uses `10sp` font size
- **Category:** 3. Visual & Color Contrast & 4. Text Scaling
- **Location:** [app_brand_tokens.dart:21](file:///C:/Users/SnyX/Desktop/ZelaCidade/packages/zela_core/lib/src/theme/app_brand_tokens.dart#L21) and [home_screen.dart:437](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L437)
- **Defect:** `AppColors.lightTextMuted` (`#64748B`) passes `4.5:1` on `#FFFFFF` (`4.76:1`) and `#F8FAFC` (`4.55:1`), but falls below `4.5:1` if used on `lightSurfaceMuted` (`#F1F5F9` -> `4.34:1`) or `lightCivicTint` (`#F0F9FF` -> `4.46:1`). Also, `home_screen.dart:437` overrides `labelSmall` (`11sp`) down to `fontSize: 10`.
- **Concrete Fix:** Darken `lightTextMuted` to `Color(0xFF52627A)` (`>= 5.5:1` across all light surfaces) and drop the `fontSize: 10` override (covered in `[H-1]`).

---

### [L-3] `RefreshIndicator` lacks a non-gesture alternative when feeds are already loaded
- **Category:** 5. Focus & Keyboard Navigation (WCAG 2.5.1 Pointer Gestures)
- **Location:** [home_screen.dart:161-164](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L161-L164)
- **Defect:** Pull-to-refresh requires a vertical drag gesture; keyboard/switch users cannot trigger `ref.read(dataRevisionProvider.notifier).bump()` unless an error occurs (`AppErrorView` provides `'Tentar novamente'`).
- **Concrete Fix:** Provide an accessible refresh icon button or `Semantics(customSemanticsActions: ...)` / header action button for keyboard/switch refresh.

---

### [L-4] Protocol search modal keeps focus on submit button after validation failure and duplicates submit logic
- **Category:** 5. Focus & Keyboard Navigation
- **Location:** [home_screen.dart:61-105](file:///C:/Users/SnyX/Desktop/ZelaCidade/01_APLICATIVO_CIDADAO/lib/features/home/presentation/home_screen.dart#L61-L105)
- **Defect:** Tapping `'Consultar andamento'` when `occ == null` leaves focus on the `FilledButton` while displaying `error` on the `TextField` above, requiring manual reverse navigation; validation logic is also duplicated between `onSubmitted` and `onPressed`.
- **Concrete Fix:** Allocate and dispose a `FocusNode` alongside `ctrl`, extract a shared `submit()` helper, call `fieldFocusNode.requestFocus()` on invalid lookup, and render the error via a `Semantics(liveRegion: true)` status text or focused `TextField` error.
