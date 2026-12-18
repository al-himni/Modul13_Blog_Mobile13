import '../utils/helpers.dart';

// ============================================================
// MODEL POST (ARTIKEL)
// ============================================================

class Post {
  final int id;
  final int? userId;
  final String title;
  final String content;
  final String? fileName;
  final String? fileUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Post({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    this.fileName,
    this.fileUrl,
    this.createdAt,
    this.updatedAt,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: int.parse(json['id'].toString()),
      userId: int.tryParse(json['user_id'].toString()),
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      fileName: json['file_name'],
      fileUrl: json['file_url'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '')?.toLocal(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '')?.toLocal(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id, 'user_id': userId, 'title': title, 'content': content,
    'file_name': fileName, 'file_url': fileUrl,
    'created_at': createdAt?.toIso8601String(), 'updated_at': updatedAt?.toIso8601String(),
  };

  factory Post.fromMap(Map<String, dynamic> map) => Post.fromJson(map);

  /// Apakah artikel punya file lampiran?
  bool get hasFile => fileUrl != null;

  /// Apakah lampirannya berupa gambar?
  bool get hasImage => hasFile && isImageFile(fileName ?? '');

  /// URL gambar + versi agar gambar lama tidak tertahan di cache.
  String get imageUrl => '$fileUrl?v=${updatedAt?.millisecondsSinceEpoch}';
}
