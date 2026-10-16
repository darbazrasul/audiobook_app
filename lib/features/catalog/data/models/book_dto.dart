import '../../domain/entities/book.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/chapter.dart';

/// Wire format for a book, as returned by `GET /books` and cached on disk.
class BookDto {
  const BookDto({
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
    required this.featured,
    required this.totalSections,
    required this.chapters,
  });

  factory BookDto.fromJson(Map<String, dynamic> json) {
    final chapters = (json['chapters'] as List<dynamic>? ?? const [])
        .map((e) => ChapterDto.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => a.index.compareTo(b.index));

    return BookDto(
      id: json['id'] as String,
      title: json['title'] as String,
      author: json['author'] as String? ?? 'Unknown author',
      narrator: json['narrator'] as String? ?? 'Unknown narrator',
      description: json['description'] as String? ?? '',
      cover: json['cover'] as String? ?? '',
      categoryId: json['categoryId'] as String? ?? '',
      published: json['published']?.toString() ?? '',
      language: json['language'] as String? ?? 'English',
      sourceUrl: json['sourceUrl'] as String? ?? '',
      featured: json['featured'] as bool? ?? false,
      totalSections: (json['totalSections'] as num?)?.toInt() ?? chapters.length,
      chapters: chapters,
    );
  }

  final String id;
  final String title;
  final String author;
  final String narrator;
  final String description;
  final String cover;
  final String categoryId;
  final String published;
  final String language;
  final String sourceUrl;
  final bool featured;
  final int totalSections;
  final List<ChapterDto> chapters;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'narrator': narrator,
        'description': description,
        'cover': cover,
        'categoryId': categoryId,
        'published': published,
        'language': language,
        'sourceUrl': sourceUrl,
        'featured': featured,
        'totalSections': totalSections,
        'chapters': chapters.map((c) => c.toJson()).toList(),
      };

  Book toEntity() => Book(
        id: id,
        title: title,
        author: author,
        narrator: narrator,
        description: description,
        cover: cover,
        categoryId: categoryId,
        published: published,
        language: language,
        sourceUrl: sourceUrl,
        isFeatured: featured,
        totalSections: totalSections,
        chapters: List.unmodifiable(chapters.map((c) => c.toEntity())),
      );
}

class ChapterDto {
  const ChapterDto({
    required this.id,
    required this.index,
    required this.title,
    required this.durationSeconds,
    required this.audioUrl,
  });

  factory ChapterDto.fromJson(Map<String, dynamic> json) => ChapterDto(
        id: json['id'] as String,
        index: (json['index'] as num).toInt(),
        title: json['title'] as String,
        durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
        audioUrl: json['audioUrl'] as String,
      );

  final String id;
  final int index;
  final String title;
  final int durationSeconds;
  final String audioUrl;

  Map<String, dynamic> toJson() => {
        'id': id,
        'index': index,
        'title': title,
        'durationSeconds': durationSeconds,
        'audioUrl': audioUrl,
      };

  Chapter toEntity() => Chapter(
        id: id,
        index: index,
        title: title,
        duration: Duration(seconds: durationSeconds),
        audioUrl: audioUrl,
      );
}

class CategoryDto {
  const CategoryDto({required this.id, required this.name});

  factory CategoryDto.fromJson(Map<String, dynamic> json) =>
      CategoryDto(id: json['id'] as String, name: json['name'] as String);

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  BookCategory toEntity() => BookCategory(id: id, name: name);
}
