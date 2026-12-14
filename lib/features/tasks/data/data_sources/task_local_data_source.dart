import 'package:hive_flutter/hive_flutter.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/storage/hive_storage.dart';

abstract interface class TaskLocalDataSource {
  Future<Box<dynamic>> open();
}

@LazySingleton(as: TaskLocalDataSource)
class HiveTaskLocalDataSource implements TaskLocalDataSource {
  const HiveTaskLocalDataSource(this._storage);

  final HiveStorage _storage;

  @override
  Future<Box<dynamic>> open() => _storage.open<dynamic>('tasks');
}
