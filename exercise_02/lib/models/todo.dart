class Todo {
  final int id;
  final String title;
  final String course;
  final bool isDone;

  const Todo({
    required this.id,
    required this.title,
    required this.course,
    required this.isDone,
  });

  factory Todo.fromJson(Map<String, dynamic> json) {
    return Todo(
      id: json['id'] as int,
      title: json['title'].toString(),
      course: (json['course'] ?? 'Umum').toString(),
      isDone: json['is_done'] == true,
    );
  }

  Todo copyWith({int? id, String? title, String? course, bool? isDone}) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      course: course ?? this.course,
      isDone: isDone ?? this.isDone,
    );
  }
}
