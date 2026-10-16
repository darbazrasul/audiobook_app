import 'dart:convert';

import 'package:audiobook_app/features/catalog/domain/entities/book.dart';
import 'package:audiobook_app/features/catalog/domain/entities/chapter.dart';

Book buildBook({String id = 'treasure-island', String title = 'Treasure Island', int chapters = 3}) {
  return Book(
    id: id,
    title: title,
    author: 'Robert Louis Stevenson',
    narrator: 'Adrian Praetzellis',
    description: 'Pirates and a map.',
    cover: 'assets/covers/treasure_island.jpg',
    categoryId: 'adventure',
    published: '1883',
    language: 'English',
    sourceUrl: 'https://archive.org/details/example',
    isFeatured: true,
    totalSections: chapters,
    chapters: [
      for (var i = 0; i < chapters; i++)
        Chapter(
          id: '$id-${i + 1}',
          index: i,
          title: 'Chapter ${i + 1}',
          duration: const Duration(minutes: 10),
          audioUrl: 'https://example.com/$id/${i + 1}.mp3',
        ),
    ],
  );
}

Map<String, dynamic> bookJson({
  required String id,
  required String title,
  String author = 'Someone',
  String categoryId = 'classics',
  bool featured = false,
}) {
  return {
    'id': id,
    'title': title,
    'author': author,
    'narrator': 'A Reader',
    'description': 'About $title.',
    'cover': 'assets/covers/$id.jpg',
    'categoryId': categoryId,
    'published': '1900',
    'featured': featured,
    'totalSections': 2,
    'language': 'English',
    'sourceUrl': 'https://archive.org/details/$id',
    'chapters': [
      {'id': '$id-01', 'index': 0, 'title': 'One', 'durationSeconds': 60, 'audioUrl': 'https://a/1.mp3'},
      {'id': '$id-02', 'index': 1, 'title': 'Two', 'durationSeconds': 120, 'audioUrl': 'https://a/2.mp3'},
    ],
  };
}

final String booksAssetJson = jsonEncode({
  'books': [
    bookJson(id: 'treasure-island', title: 'Treasure Island', author: 'Stevenson', categoryId: 'adventure', featured: true),
    bookJson(id: 'time-machine', title: 'The Time Machine', author: 'H. G. Wells', categoryId: 'science-fiction'),
  ],
});

final String categoriesAssetJson = jsonEncode({
  'categories': [
    {'id': 'adventure', 'name': 'Adventure'},
    {'id': 'science-fiction', 'name': 'Science Fiction'},
  ],
});
