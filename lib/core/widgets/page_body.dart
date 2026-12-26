import 'package:material_ui/material_ui.dart';

/// Keeps a screen's content inside the safe area and, on tablets and in
/// landscape, no wider than is comfortable to read.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});

  static const maxWidth = 640.0;

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: SizedBox(width: maxWidth, child: child),
    ),
  );
}
