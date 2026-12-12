// The approved assignment uses the SDK Material widgets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/storage/hive_storage.dart';

@lazySingleton
class ThemePreferences {
  const ThemePreferences(this._storage);

  final HiveStorage _storage;

  Future<ThemeMode> read() async {
    final box = await _storage.open<String>('settings');
    return box.get('theme') == ThemeMode.dark.name
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  Future<void> write(ThemeMode mode) async {
    final box = await _storage.open<String>('settings');
    await box.put('theme', mode.name);
  }
}

sealed class ThemeEvent {
  const ThemeEvent();
}

final class ThemeStarted extends ThemeEvent {
  const ThemeStarted();
}

final class ThemeSelected extends ThemeEvent {
  const ThemeSelected(this.mode);
  final ThemeMode mode;
}

class ThemeState {
  const ThemeState(this.mode, {this.error});
  final ThemeMode mode;
  final String? error;
}

@injectable
class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  ThemeBloc(ThemePreferences preferences)
    : super(const ThemeState(ThemeMode.light)) {
    var savedMode = ThemeMode.light;
    var revision = 0;
    var pending = Future<void>.value();

    on<ThemeEvent>((event, emit) async {
      final request = ++revision;
      final appearance = switch (event) {
        ThemeStarted() => null,
        ThemeSelected(:final mode) =>
          mode.isDark ? ThemeMode.dark : ThemeMode.light,
      };

      if (appearance != null) emit(ThemeState(appearance));

      // Keep storage operations in order while the UI responds to each tap.
      pending = pending.then((_) async {
        try {
          if (appearance == null) {
            savedMode = await preferences.read();
            if (request == revision) emit(ThemeState(savedMode));
          } else {
            await preferences.write(appearance);
            savedMode = appearance;
          }
        } catch (_) {
          if (request == revision) {
            emit(
              ThemeState(
                savedMode,
                error: appearance == null
                    ? 'Could not load the saved appearance.'
                    : 'Could not save the appearance. Try again.',
              ),
            );
          }
        }
      });
      await pending;
    });
  }
}
