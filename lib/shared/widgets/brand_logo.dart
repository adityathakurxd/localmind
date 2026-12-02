import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// The LocalMind brain symbol, without the wordmark.
class BrandSymbol extends StatelessWidget {
  const BrandSymbol({this.size = 32, this.color, super.key});

  final double size;

  /// Draws the symbol in one colour, e.g. white on a dark background.
  final Color? color;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/symbol.png',
    width: size,
    height: size,
    color: color,
    colorBlendMode: color == null ? null : BlendMode.srcIn,
    semanticLabel: AppConstants.appName,
  );
}

/// The symbol with the "LocalMind" wordmark.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({this.height = 32, super.key});

  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/wordmark.png',
    height: height,
    semanticLabel: AppConstants.appName,
  );
}
