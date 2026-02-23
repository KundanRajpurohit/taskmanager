import 'package:taskmanager/features/auth/data/task_model.dart';

import '../../../core/api/dio_client.dart';

class TaskRepository {
  Future<List<Task>> getTasks() async {
    final response = await DioClient.dio.get('/tasks');
    return (response.data as List).map((e) => Task.fromJson(e)).toList();
  }

  Future<void> createTask(String title) async {
    await DioClient.dio.post('/tasks', data: {'title': title});
  }

Future<void> updateTask({
  required String id,
  required String title,
}) async {
  await DioClient.dio.patch(
    '/tasks/$id',
    data: {'title': title},
  );
}
  Future<void> toggleTask(String id) async {
  await DioClient.dio.patch('/tasks/$id/toggle');
}

  Future<void> deleteTask(String id) async {
    await DioClient.dio.delete('/tasks/$id');
  }
}
