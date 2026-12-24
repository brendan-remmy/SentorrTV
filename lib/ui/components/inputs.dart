import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/layout/adaptive.dart';
import '../shared/theme/theme.dart';
import 'surface.dart';

/// Raised text input with a 2-unit focus border and inline error text.
class STextField extends StatefulWidget {
  const STextField({
    super.key,
    this.controller,
    this.hint,
    this.semanticLabel,
    this.prefixIcon,
    this.errorText,
    this.width,
    this.technical = false,
    this.textAlign = TextAlign.start,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction,
    this.trailing,
    this.obscureText = false,
  });

  final TextEditingController? controller;
  final String? hint;
  final String? semanticLabel;
  final IconData? prefixIcon;
  final String? errorText;
  final double? width;

  /// Numbers, sizes and paths use the technical role.
  final bool technical;
  final TextAlign textAlign;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Caller-owned; the field makes its own when omitted.
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;

  /// Inline action after the text, e.g. a clear button.
  final Widget? trailing;

  /// Hides what is typed, e.g. a password.
  final bool obscureText;

  @override
  State<STextField> createState() => _STextFieldState();
}

class _STextFieldState extends State<STextField> {
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());
  bool _editing = false;
  bool _sawKeyboard = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(STextField old) {
    super.didUpdateWidget(old);
    if (old.focusNode == widget.focusNode) return;
    (old.focusNode ?? _ownFocus)?.removeListener(_onFocus);
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (!_focus.hasFocus && _editing) {
      _editing = false;
      _sawKeyboard = false;
    }
    if (_focus.hasFocus && mounted && context.input == InputMode.remote) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Scrollable.ensureVisible(
            context,
            alignment: 0.35,
            duration: const Duration(milliseconds: 180),
          );
        }
      });
    }
    if (mounted) setState(() {});
  }

  void _startEditing() {
    if (_editing) return;
    setState(() {
      _editing = true;
      _sawKeyboard = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_editing) return;
      _focus.requestFocus();
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    });
  }

  void _stopEditing() {
    if (!_editing) return;
    setState(() {
      _editing = false;
      _sawKeyboard = false;
    });
    SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  KeyEventResult _handleRemoteKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.gameButtonA) {
      _startEditing();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final remote = context.input == InputMode.remote;
    if (remote && _editing) {
      final inset = MediaQuery.viewInsetsOf(context).bottom;
      if (inset > 0) {
        _sawKeyboard = true;
      } else if (_sawKeyboard) {
        _sawKeyboard = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _editing) _stopEditing();
        });
      }
    }
    final remoteNav = remote && !_editing;
    final hasError = widget.errorText != null;
    final focused = _focus.hasFocus;
    final borderColor = hasError
        ? c.error
        : focused
        ? c.focus
        : c.borderControl;
    final textStyle =
        (widget.technical ? context.type.technical : context.type.bodySmall)
            .copyWith(color: c.foreground);
    final field = TextField(
      controller: widget.controller,
      focusNode: remoteNav ? null : _focus,
      readOnly: remoteNav,
      showCursor: !remoteNav,
      style: textStyle,
      textAlign: widget.textAlign,
      cursorColor: c.foreground,
      cursorWidth: 1.5,
      onChanged: widget.onChanged,
      onSubmitted: (value) {
        widget.onSubmitted?.call(value);
        if (remote && _editing) _stopEditing();
      },
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      textInputAction: widget.textInputAction,
      obscureText: widget.obscureText,
      decoration: InputDecoration.collapsed(
        hintText: widget.hint,
        hintStyle: textStyle.copyWith(color: c.foregroundMuted),
      ),
    );
    final input = remoteNav
        ? Focus(
            focusNode: _focus,
            onKeyEvent: _handleRemoteKey,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _startEditing,
              child: ExcludeFocus(child: IgnorePointer(child: field)),
            ),
          )
        : field;
    return SizedBox(
      width: widget.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          DepthBox(
            style: context.depth.of(SurfaceDepth.raised),
            radius: Radii.control,
            minHeight: context.density.control,
            border: Border.all(
              color: borderColor,
              width: focused || hasError ? Borders.focus : Borders.edge,
            ),
            padding: const EdgeInsets.symmetric(horizontal: Space.s12),
            child: Row(
              children: [
                if (widget.prefixIcon != null) ...[
                  Icon(
                    widget.prefixIcon,
                    size: IconSizes.metadata,
                    color: c.foregroundMuted,
                  ),
                  const SizedBox(width: Space.s8),
                ],
                Expanded(
                  child: Semantics(
                    label: widget.semanticLabel,
                    textField: true,
                    child: input,
                  ),
                ),
                if (widget.trailing != null) ...[
                  const SizedBox(width: Space.s8),
                  widget.trailing!,
                ],
              ],
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: Space.s4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: IconSizes.metadata,
                  color: c.error,
                ),
                const SizedBox(width: Space.s4),
                Text(
                  widget.errorText!,
                  style: context.type.caption.copyWith(color: c.error),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
