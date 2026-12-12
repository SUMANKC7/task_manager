import 'package:hive_flutter/hive_flutter.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class HiveStorage {
  Future<void>? _initializing;

  Future<void> _initialize() async {
    try {
      await Hive.initFlutter();
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }

  Future<Box<T>> open<T>(String boxName) async {
    await (_initializing ??= _initialize());
    return Hive.openBox<T>(boxName);
  }
}
