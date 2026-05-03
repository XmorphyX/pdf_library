class Book {
  final String id;
  final String title;
  final String filePath;
  final String? thumbnailPath;
  int lastPage;
  final int totalPages;
  final DateTime addedAt;

  Book({
    required this.id,
    required this.title,
    required this.filePath,
    this.thumbnailPath,
    this.lastPage = 0,
    required this.totalPages,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'filePath': filePath,
        'thumbnailPath': thumbnailPath,
        'lastPage': lastPage,
        'totalPages': totalPages,
        'addedAt': addedAt.toIso8601String(),
      };

  factory Book.fromJson(Map<String, dynamic> json) => Book(
        id: json['id'] as String,
        title: json['title'] as String,
        filePath: json['filePath'] as String,
        thumbnailPath: json['thumbnailPath'] as String?,
        lastPage: json['lastPage'] as int? ?? 0,
        totalPages: json['totalPages'] as int? ?? 0,
        addedAt: DateTime.parse(json['addedAt'] as String),
      );

  Book copyWith({int? lastPage}) => Book(
        id: id,
        title: title,
        filePath: filePath,
        thumbnailPath: thumbnailPath,
        lastPage: lastPage ?? this.lastPage,
        totalPages: totalPages,
        addedAt: addedAt,
      );
}