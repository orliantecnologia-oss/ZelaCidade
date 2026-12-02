import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Superfície interativa acessível com hit area mínima >= 48x48dp,
/// navegação completa por teclado/switch (`FocusableActionDetector` + anel de foco),
/// semântica única mesclada (`MergeSemantics`), micro-animação e `disableAnimations`.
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
    this.selected,
    this.toggled,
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
  final bool? selected;
  final bool? toggled;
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

    final inner = AnimatedScale(
      scale: (_pressed && !reduceMotion) ? 0.97 : 1.0,
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: _focused
              ? Border.all(color: focusColor, width: 2.2)
              : null,
        ),
        child: widget.excludeChildSemantics
            ? ExcludeSemantics(child: widget.child)
            : widget.child,
      ),
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: isInteractive,
        selected: widget.selected,
        toggled: widget.toggled,
        label: widget.semanticLabel,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minSize,
            minHeight: widget.minSize,
          ),
          child: FocusableActionDetector(
            enabled: isInteractive,
            focusNode: widget.focusNode,
            autofocus: widget.autofocus,
            mouseCursor: isInteractive
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onShowFocusHighlight: (focused) {
              if (_focused != focused) setState(() => _focused = focused);
            },
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            },
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  _activate();
                  return null;
                },
              ),
              ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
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
              child: inner,
            ),
          ),
        ),
      ),
    );
  }
}
