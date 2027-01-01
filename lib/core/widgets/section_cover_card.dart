import 'package:flutter/material.dart';
import 'glass_card.dart';

/// Shared layout for section launchers, based on the My Dictionary card.
class SectionCoverCard extends StatelessWidget {
  const SectionCoverCard({
    super.key,
    required this.title,
    required this.imagePath,
    required this.accent,
    required this.onTap,
    this.fitWholeCover = false,
  });

  final String title;
  final String imagePath;
  final Color accent;
  final VoidCallback onTap;
  final bool fitWholeCover;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: GlassCard(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.only(bottom: 12),
      radius: 20,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 88,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (fitWholeCover)
                _ArtworkCover(imagePath: imagePath)
              else
                Image.asset(
                  imagePath,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) => DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [accent.withValues(alpha: .28), const Color(0xFF171D26)],
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 9, offset: Offset(0, 2))],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The source artwork sits low and to the right in these wide covers.
/// Crop only the surrounding empty background, not the artwork itself.
/// Coordinates are normalized to the original image, including a little
/// breathing room around each subject.
class _ArtworkCover extends StatelessWidget {
  const _ArtworkCover({required this.imagePath});
  final String imagePath;

  static const _bounds = <String, Rect>{
    'assets/section_cards/meditation/meditation.png': Rect.fromLTRB(.55, .30, .98, .89),
    'assets/section_cards/library/library.png': Rect.fromLTRB(.51, .32, .98, .88),
    'assets/section_cards/videoteka/videoteka.png': Rect.fromLTRB(.52, .36, .99, .87),
    'assets/section_cards/audio_library/audio-library.png': Rect.fromLTRB(.56, .34, .99, .88),
    'assets/section_cards/intellectual_pause/intellectual-pause.png': Rect.fromLTRB(.46, .20, .99, .84),
  };

  @override
  Widget build(BuildContext context) {
    final bounds = _bounds[imagePath];
    if (bounds == null) {
      return Image.asset(imagePath, fit: BoxFit.cover);
    }
    final aspect = imagePath.contains('audio_library/') ? 2.0 : 1672 / 941;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        // Fill the card vertically with the subject. Limit the right-hand
        // area so the title remains readable on narrow screens.
        final scale = (height * .96 / bounds.height).clamp(
          0.0, width * .54 / (bounds.width * aspect),
        ).toDouble();
        final cropWidth = bounds.width * aspect * scale;
        final cropHeight = bounds.height * scale;
        final imageWidth = aspect * scale;
        final imageHeight = scale;
        return ColoredBox(
          color: const Color(0xFF080909),
          child: Stack(
            children: [
              Positioned(
                right: width * .015,
                top: (height - cropHeight) / 2,
                width: cropWidth,
                height: cropHeight,
                child: ClipRect(
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        left: -bounds.left * imageWidth,
                        top: -bounds.top * imageHeight,
                        width: imageWidth,
                        height: imageHeight,
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.fill,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
