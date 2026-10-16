import 'package:equatable/equatable.dart';

import 'chapter.dart';

class Book extends Equatable {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.narrator,
    required this.description,
    required this.cover,
    required this.categoryId,
    required this.published,
    required this.language,
    required this.sourceUrl,
    required this.isFeatured,
    required this.totalSections,
    required this.chapters,
  });

  final String id;
  final String title;
  final String author;
  final String narrator;
  final String description;

  /// An asset path (`assets/...`) or an absolute `http(s)` URL.
  final String cover;
  final String categoryId;
  final String published;
  final String language;

  /// Where the recording comes from (LibriVox / archive.org).
  final String sourceUrl;
  final bool isFeatured;

  /// Sections in the full recording; [chapters] may include only some of them.
  final int totalSections;
  final List<Chapter> chapters;

  Duration get totalDuration =>
      chapters.fold(Duration.zero, (sum, chapter) => sum + chapter.duration);

  /// Time elapsed before the start of chapter [index].
  Duration offsetOf(int index) => chapters
      .take(index < 0 ? 0 : index)
      .fold(Duration.zero, (sum, chapter) => sum + chapter.duration);

  @override
  List<Object?> get props => [
        id,
        title,
        author,
        narrator,
        description,
        cover,
        categoryId,
        published,
        language,
        sourceUrl,
        isFeatured,
        totalSections,
        chapters,
      ];
}
