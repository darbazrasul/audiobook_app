import 'package:equatable/equatable.dart';

class BookCategory extends Equatable {
  const BookCategory({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
