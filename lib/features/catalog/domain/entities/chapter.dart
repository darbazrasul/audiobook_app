import 'package:equatable/equatable.dart';

class Chapter extends Equatable {
  const Chapter({
    required this.id,
    required this.index,
    required this.title,
    required this.duration,
    required this.audioUrl,
  });

  /// Globally unique, e.g. `treasure-island-01`. Also the download key.
  final String id;

  /// Zero-based position inside the book.
  final int index;
  final String title;
  final Duration duration;
  final String audioUrl;

  @override
  List<Object?> get props => [id, index, title, duration, audioUrl];
}
