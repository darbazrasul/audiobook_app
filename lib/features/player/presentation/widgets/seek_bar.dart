import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/duration_format.dart';
import '../bloc/player_bloc.dart';

/// Chapter scrubber. While dragging it shows the drag position locally and
/// only seeks once the finger lifts, so the audio doesn't stutter.
class SeekBar extends StatefulWidget {
  const SeekBar({super.key});

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (position, duration, buffered, speed) = context.select(
      (PlayerBloc b) => (b.state.position, b.state.duration, b.state.bufferedPosition, b.state.speed),
    );

    final totalMs = duration.inMilliseconds;
    final maxValue = totalMs > 0 ? totalMs.toDouble() : 1.0;
    final value = (_dragValue ?? position.inMilliseconds.toDouble()).clamp(0.0, maxValue).toDouble();
    final shown = Duration(milliseconds: value.round());
    final remaining = shown >= duration ? Duration.zero : duration - shown;
    final remainingAtSpeed = Duration(milliseconds: (remaining.inMilliseconds / (speed <= 0 ? 1 : speed)).round());
    final muted = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            secondaryActiveTrackColor: theme.colorScheme.primary.withValues(alpha: 0.35),
          ),
          child: Slider(
            value: value,
            max: maxValue,
            secondaryTrackValue: buffered.inMilliseconds.toDouble().clamp(0.0, maxValue).toDouble(),
            semanticFormatterCallback: (v) => '${Duration(milliseconds: v.round()).clock} of ${duration.clock}',
            onChangeStart: totalMs > 0 ? (v) => setState(() => _dragValue = v) : null,
            onChanged: totalMs > 0 ? (v) => setState(() => _dragValue = v) : null,
            onChangeEnd: totalMs > 0
                ? (v) {
                    context.read<PlayerBloc>().add(PlayerSeekRequested(Duration(milliseconds: v.round())));
                    setState(() => _dragValue = null);
                  }
                : null,
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Text(shown.clock, style: muted),
              const Spacer(),
              Text('-${remainingAtSpeed.clock}', style: muted),
            ],
          ),
        ),
      ],
    );
  }
}
