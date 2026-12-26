import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// The icon's 習 seal, pressed onto a finished session. Decorative: the text
/// beside it already says the session is over.
class HankoStamp extends StatelessWidget {
  const HankoStamp({super.key, required this.size, this.questionFamily});

  final double size;
  final String? questionFamily;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeIn,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.scale(scale: 1.5 - 0.5 * value, child: child),
        ),
        child: Transform.rotate(
          angle: -0.07,
          child: Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.05),
            decoration: BoxDecoration(
              color: colors.hanko,
              borderRadius: BorderRadius.circular(size * 0.14),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: colors.onHanko.withValues(alpha: 0.8),
                  width: size * 0.02,
                ),
                borderRadius: BorderRadius.circular(size * 0.1),
              ),
              child: Center(
                child: Text(
                  '習',
                  locale: const Locale('ja'),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontFamily: questionFamily,
                    fontSize: size * 0.6,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: colors.onHanko,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
