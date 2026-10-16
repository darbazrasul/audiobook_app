import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/player_bloc.dart';

/// Play/pause with a buffering ring and an animated icon morph.
class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({super.key, this.size = 72, this.filled = true});

  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (isPlaying, isBusy) = context.select((PlayerBloc b) => (b.state.isPlaying, b.state.isBusy));
    final iconColor = filled ? scheme.onPrimary : scheme.onSurface;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isBusy)
            SizedBox.square(
              dimension: size - 4,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: filled ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          Material(
            color: filled ? scheme.primary : Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.read<PlayerBloc>().add(const PlayerPlayPauseToggled()),
              child: SizedBox.square(
                dimension: filled ? size - 10 : size - 8,
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: isPlaying ? 1 : 0),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    builder: (context, value, _) => AnimatedIcon(
                      icon: AnimatedIcons.play_pause,
                      progress: AlwaysStoppedAnimation<double>(value),
                      size: size * 0.5,
                      color: iconColor,
                      semanticLabel: isPlaying ? 'Pause' : 'Play',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
