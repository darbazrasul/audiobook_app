import 'package:hive_ce_flutter/hive_flutter.dart';

/// Every Hive box the app uses. Values are JSON strings or primitives, so no
/// generated type adapters are needed.
abstract final class HiveBoxes {
  static const String catalogCache = 'catalog_cache';
  static const String favorites = 'favorites';
  static const String progress = 'listening_progress';
  static const String downloads = 'downloads';
  static const String settings = 'settings';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Future.wait([
      Hive.openBox<String>(catalogCache),
      Hive.openBox<bool>(favorites),
      Hive.openBox<String>(progress),
      Hive.openBox<String>(downloads),
      Hive.openBox<dynamic>(settings),
    ]);
  }
}
