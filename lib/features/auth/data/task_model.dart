class Task {
  final String id;
  final String title;
  final bool status;

  Task({required this.id, required this.title, required this.status});

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      status: json['status'] == true,
    );
  }
}
