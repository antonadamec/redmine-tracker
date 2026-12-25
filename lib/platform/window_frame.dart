import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

import '../ui/theme.dart';

/// Tlačidlá okna. Sú nad dialógmi, aby sa okno dalo skryť aj vtedy.
class WindowButtons extends StatefulWidget {
  const WindowButtons(this.window, {super.key});
  final Window window;
  @override
  State<WindowButtons> createState() => _WindowButtonsState();
}

class _WindowButtonsState extends State<WindowButtons> {
  Window get window => widget.window;
  late bool _maximized = window.isMaximized;
  late final int _listener;

  @override
  void initState() {
    super.initState();
    _listener = window.addListener((event) {
      if (event is WindowMaximizedEvent ||
          event is WindowRestoredEvent ||
          event is WindowResizedEvent) {
        final now = window.isMaximized;
        if (mounted && now != _maximized) setState(() => _maximized = now);
      }
    });
  }

  @override
  void dispose() {
    window.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button('Minimalizovať', Icons.remove_rounded, window.minimize),
        MaximizeButtonArea(
          window: window,
          child: _button(
            _maximized ? 'Obnoviť veľkosť' : 'Maximalizovať',
            _maximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
            () => _maximized ? window.unmaximize() : window.maximize(),
          ),
        ),
        _button('Zavrieť', Icons.close_rounded, window.close, close: true),
      ],
    ),
  );

  Widget _button(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    bool close = false,
  }) {
    final c = context.c;
    return Semantics(
      label: label,
      button: true,
      child: SizedBox(
        width: 46,
        height: 48,
        child: TextButton(
          onPressed: onPressed,
          style: ButtonStyle(
            padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            minimumSize: const WidgetStatePropertyAll(Size.zero),
            shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
            splashFactory: NoSplash.splashFactory,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            backgroundColor: WidgetStateProperty.resolveWith(
              (s) => !s.contains(WidgetState.hovered)
                  ? Colors.transparent
                  : close
                  ? const Color(0xFFC42B1C)
                  : c.soft,
            ),
            foregroundColor: WidgetStateProperty.resolveWith(
              (s) => close && s.contains(WidgetState.hovered)
                  ? Colors.white
                  : c.ink,
            ),
          ),
          child: Icon(icon, size: icon == Icons.filter_none_rounded ? 13 : 17),
        ),
      ),
    );
  }
}
