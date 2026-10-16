import 'package:equatable/equatable.dart';

import '../../catalog/domain/entities/book.dart';

/// Where the listener is in a book.
class ListeningProgress extends Equatable {
  const ListeningProgress({
    required this.bookId,
    required this.chapterIndex,
    required this.position,
    required this.updatedAt,
    this.isFinished = false,
  });

  factory ListeningProgress.fromJson(Map<String, dynamic> json) => ListeningProgress(
        bookId: json['bookId'] as String,
        chapterIndex: (json['chapterIndex'] as num).toInt(),
        position: Duration(milliseconds: (json['positionMs'] as num).toInt()),
        updatedAt: DateTime.fromMillisecondsSinceEpoch((json['updatedAt'] as num).toInt()),
        isFinished: json['isFinished'] as bool? ?? false,
      );

  final String bookId;
  final int chapterIndex;

  /// Position inside chapter [chapterIndex].
  final Duration position;
  final DateTime updatedAt;
  final bool isFinished;

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'chapterIndex': chapterIndex,
        'positionMs': position.inMilliseconds,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'isFinished': isFinished,
      };

  /// 0.0 – 1.0 across the whole book.
  double fractionOf(Book book) {
    if (isFinished) return 1;
    final total = book.totalDuration.inMilliseconds;
    if (total <= 0) return 0;
    final listened = book.offsetOf(chapterIndex) + position;
    return (listened.inMilliseconds / total).clamp(0.0, 1.0).toDouble();
  }

  Duration remainingIn(Book book) {
    if (isFinished) return Duration.zero;
    final remaining = book.totalDuration - (book.offsetOf(chapterIndex) + position);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  @override
  List<Object?> get props => [bookId, chapterIndex, position, updatedAt, isFinished];
}
