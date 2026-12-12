// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:task_management_application/app/dependencies.dart' as _i1035;
import 'package:task_management_application/core/storage/hive_storage.dart'
    as _i776;
import 'package:task_management_application/features/tasks/data/data_sources/task_local_data_source.dart'
    as _i379;
import 'package:task_management_application/features/tasks/data/repositories/hive_task_repository.dart'
    as _i15;
import 'package:task_management_application/features/tasks/domain/repositories/task_repository.dart'
    as _i161;
import 'package:task_management_application/features/tasks/domain/use_cases/task_use_cases.dart'
    as _i880;
import 'package:task_management_application/features/tasks/presentation/bloc/tasks_bloc.dart'
    as _i614;
import 'package:task_management_application/features/theme/presentation/bloc/theme_bloc.dart'
    as _i675;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final domainModule = _$DomainModule();
    gh.lazySingleton<_i776.HiveStorage>(() => _i776.HiveStorage());
    gh.lazySingleton<_i675.ThemePreferences>(
      () => _i675.ThemePreferences(gh<_i776.HiveStorage>()),
    );
    gh.factory<_i675.ThemeBloc>(
      () => _i675.ThemeBloc(gh<_i675.ThemePreferences>()),
    );
    gh.lazySingleton<_i379.TaskLocalDataSource>(
      () => _i379.HiveTaskLocalDataSource(gh<_i776.HiveStorage>()),
    );
    gh.lazySingleton<_i161.TaskRepository>(
      () => _i15.HiveTaskRepository(gh<_i379.TaskLocalDataSource>()),
    );
    gh.factory<_i880.TaskUseCases>(
      () => domainModule.taskUseCases(gh<_i161.TaskRepository>()),
    );
    gh.factory<_i614.TasksBloc>(
      () => _i614.TasksBloc(gh<_i880.TaskUseCases>()),
    );
    return this;
  }
}

class _$DomainModule extends _i1035.DomainModule {}
