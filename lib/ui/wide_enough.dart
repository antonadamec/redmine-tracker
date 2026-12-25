import 'package:material_ui/material_ui.dart';

/// Obrazovky počítajú s oknom aspoň ako na Windows, v užšom prehliadači sa
/// posúvajú do strán.
class WideEnough extends StatelessWidget {
  const WideEnough({super.key, required this.child});
  final Widget child;
  static const width = 1040.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final narrow = box.maxWidth < width;
      final size = Size(narrow ? width : box.maxWidth, box.maxHeight);
      // Strom ostáva rovnaký aj pri zmene šírky, aby appka nezačala odznova.
      return Directionality(
        textDirection: TextDirection.ltr,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: narrow ? null : const NeverScrollableScrollPhysics(),
          child: SizedBox.fromSize(
            size: size,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(size: size),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}
