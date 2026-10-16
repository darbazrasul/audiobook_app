import 'package:flutter/material.dart';

/// A book cover from an asset path or URL, with consistent corners and
/// shadow, decoded at display size, and a typographic fallback.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.cover,
    required this.title,
    this.width,
    this.radius = 10,
    this.elevation = 2,
  });

  final String cover;
  final String title;
  final double? width;
  final double radius;
  final double elevation;

  static const double aspectRatio = 2 / 3;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(radius);

    Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final logicalWidth = constraints.hasBoundedWidth ? constraints.maxWidth : 200.0;
        final pixels = (logicalWidth * MediaQuery.devicePixelRatioOf(context)).round();
        final cacheWidth = pixels > 0 ? pixels : null;
        final fallback = _Fallback(title: title);
        if (cover.isEmpty) return fallback;
        return cover.startsWith('http')
            ? Image.network(
                cover,
                fit: BoxFit.cover,
                cacheWidth: cacheWidth,
                errorBuilder: (_, _, _) => fallback,
                loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
              )
            : Image.asset(
                cover,
                fit: BoxFit.cover,
                cacheWidth: cacheWidth,
                errorBuilder: (_, _, _) => fallback,
              );
      },
    );

    content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: elevation <= 0
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 6 * elevation,
                  offset: Offset(0, 2 * elevation),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: ColoredBox(color: scheme.surfaceContainerHighest, child: content),
      ),
    );

    return SizedBox(
      width: width,
      child: AspectRatio(aspectRatio: aspectRatio, child: content),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.colorScheme.primaryContainer, theme.colorScheme.tertiaryContainer],
        ),
      ),
      padding: const EdgeInsets.all(12),
      alignment: Alignment.center,
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium?.copyWith(
          fontFamily: 'Literata',
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
