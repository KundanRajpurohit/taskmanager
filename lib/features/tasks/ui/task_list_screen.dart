import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskmanager/features/auth/data/task_model.dart';
import 'package:taskmanager/features/tasks/state/task_optmistic_provider.dart';
import 'package:taskmanager/features/tasks/state/task_provider.dart';
import 'package:taskmanager/features/tasks/ui/add_task_bottomsheet.dart';
import 'package:taskmanager/features/tasks/ui/edit_task_bottomsheet.dart';
import 'package:taskmanager/features/tasks/ui/empty_state.dart';
import 'package:taskmanager/features/tasks/ui/logout_dialogue.dart';
import '../../auth/state/auth_provider.dart';

import '../state/task_filter.dart';

class TaskListScreen extends ConsumerWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3, // All, Active, Done
      child: _TaskScaffold(),
    );
  }
}

class _TaskScaffold extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(tasksProvider);

    void showAddTaskSheet(BuildContext context) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AddTaskBottomSheet(),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Tasks',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              showDialog(
                context: context,
                barrierDismissible: true,
                builder: (_) => const LogoutDialog(),
              );
            },
          ),
        ],
        bottom: TabBar(
          onTap: (index) {
            ref.read(taskFilterProvider.notifier).state =
                TaskFilter.values[index];
          },
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Active'),
            Tab(text: 'Done'),
          ],
        ),
      ),
      body: tasksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (e, _) => _ErrorState(
              message: e.toString(),
              onRetry: () => ref.invalidate(tasksProvider),
            ),
        data: (tasks) {
          print(tasks.map((t) => '${t.id} ${t.status}').toList());
          if (tasks.isEmpty) {
            return const EmptyTasksView();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(tasksProvider);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: tasks.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final task = tasks[index];

                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 300 + index * 40),
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, (1 - value) * 20),
                        child: child,
                      ),
                    );
                  },
                  child: _TaskDismissible(task: task),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showAddTaskSheet(context),
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class _TaskCard extends ConsumerWidget {
  final Task task;

  const _TaskCard({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(taskRepositoryProvider);
    final optimisticMap = ref.watch(taskOptimisticProvider);

    final effectiveStatus = optimisticMap[task.id] ?? task.status;

    return Card(
      child: ListTile(
        // onTap: () {
        //   showModalBottomSheet(
        //     context: context,
        //     isScrollControlled: true,
        //     backgroundColor: Colors.transparent,
        //     builder: (_) => EditTaskBottomSheet(task: task),
        //   );
        // },
        title: Text(
          task.title,
          style: TextStyle(
            decoration: effectiveStatus ? TextDecoration.lineThrough : null,
          ),
        ),
        trailing: IconButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => EditTaskBottomSheet(task: task),
            );
          },
          icon: Icon(Icons.edit),
        ),
        leading: Checkbox(
          value: effectiveStatus,
          onChanged: (_) async {
            // optimistic UI
            ref.read(taskOptimisticProvider.notifier).update((state) {
              return {...state, task.id: !task.status};
            });

            try {
              await repo.toggleTask(task.id);

              // clear optimistic override
              ref.read(taskOptimisticProvider.notifier).update((state) {
                final copy = {...state};
                copy.remove(task.id);
                return copy;
              });

              ref.invalidate(tasksProvider);
            } catch (e) {
              // rollback
              ref.read(taskOptimisticProvider.notifier).update((state) {
                final copy = {...state};
                copy.remove(task.id);
                return copy;
              });
            }
          },
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final TaskFilter filter;

  const _EmptyState({required this.filter});

  @override
  Widget build(BuildContext context) {
    final text = switch (filter) {
      TaskFilter.active => 'No active tasks 🎉',
      TaskFilter.completed => 'No completed tasks yet',
      TaskFilter.all => 'No tasks yet. Add one!',
    };

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.inbox, size: 64, color: Colors.grey),
          const SizedBox(height: 12),
          Text(text, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _TaskDismissible extends ConsumerWidget {
  final Task task;

  const _TaskDismissible({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder:
              (_) => AlertDialog(
                title: const Text('Delete task?'),
                content: const Text('This action cannot be undone.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
        );
      },
      onDismissed: (_) async {
        await ref.read(taskRepositoryProvider).deleteTask(task.id);

        ref.invalidate(tasksProvider);
      },
      child: _TaskCard(task: task),
    );
  }
}
