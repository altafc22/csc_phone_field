import 'package:material_ui/material_ui.dart';

import 'country.dart';

/// The flag of a country, which looks the same on every platform.
class CscFlag extends StatelessWidget {
  /// Creates a flag.
  const CscFlag(
    this.country, {
    super.key,
    this.width = 24,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(3)),
  });

  /// Creates a round flag.
  CscFlag.circle(this.country, {super.key, double size = 24})
    : width = size,
      height = size,
      borderRadius = BorderRadius.circular(size / 2);

  /// The country.
  final CscPhoneCountry country;

  /// Width.
  final double width;

  /// Height, or three quarters of [width] if null.
  final double? height;

  /// Rounds the corners.
  final BorderRadius borderRadius;

  static const _columns = 16;
  static const _cell = Size(72, 54);

  /// The picture that holds all flags.
  static const ImageProvider image = AssetImage(
    'assets/flags.webp',
    package: 'csc_phone_field',
  );

  /// Loads the flags before they are needed, so that they are there from the
  /// first frame.
  static Future<void> precache(BuildContext context) =>
      precacheImage(image, context);

  @override
  Widget build(BuildContext context) {
    final height = this.height ?? width * 0.75;
    // Fill the box, and cut off what does not fit.
    final scale = width / height > _cell.width / _cell.height
        ? width / _cell.width
        : height / _cell.height;
    final cell = _cell * scale;
    final index = country.rules.index;
    final rows = (CscPhoneCountry.values.length / _columns).ceil();
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: borderRadius,
          // White flags need an edge on a white background.
          border: Border.all(color: const Color(0x1F000000), width: 0.5),
        ),
        decoration: BoxDecoration(borderRadius: borderRadius),
        child: Stack(
          // The flags are in rows from the left in every language.
          textDirection: TextDirection.ltr,
          children: [
            Positioned(
              left: -(index % _columns) * cell.width - (cell.width - width) / 2,
              top:
                  -(index ~/ _columns) * cell.height -
                  (cell.height - height) / 2,
              width: cell.width * _columns,
              height: cell.height * rows,
              child: const Image(
                image: image,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
