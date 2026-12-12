import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../features/tasks/domain/repositories/task_repository.dart';
import '../features/tasks/domain/use_cases/task_use_cases.dart';
import 'dependencies.config.dart';

@InjectableInit()
void configureDependencies(GetIt services) => services.init();

@module
abstract class DomainModule {
  TaskUseCases taskUseCases(TaskRepository repository) =>
      TaskUseCases(repository);
}
