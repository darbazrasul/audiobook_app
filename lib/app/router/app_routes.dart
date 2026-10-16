abstract final class AppRoutes {
  static const String home = '/home';
  static const String search = '/search';
  static const String library = '/library';
  static const String settings = '/settings';
  static const String player = '/player';

  static const String bookPattern = '/book/:id';
  static String book(String id) => '/book/$id';
}
