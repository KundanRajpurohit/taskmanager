import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskmanager/features/auth/data/task_model.dart';
import '../data/task_repository.dart';

import 'task_filter.dart';

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepository(),
);

final taskFilterProvider = StateProvider<TaskFilter>((ref) => TaskFilter.all);

final tasksProvider = FutureProvider<List<Task>>((ref) async {
  final repo = ref.read(taskRepositoryProvider);
  final tasks = await repo.getTasks();

  final filter = ref.watch(taskFilterProvider);

  switch (filter) {
    case TaskFilter.active:
      return tasks.where((t) => !t.status).toList();
    case TaskFilter.completed:
      return tasks.where((t) => t.status).toList();
    case TaskFilter.all:
    default:
      return tasks;
  }
});
