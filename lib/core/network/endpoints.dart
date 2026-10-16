abstract final class Endpoints {
  static const String books = '/books';
  static String book(String id) => '/books/$id';
  static const String categories = '/categories';
}
