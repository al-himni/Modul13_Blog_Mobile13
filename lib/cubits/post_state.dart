import '../models/post.dart';

// ============================================================
// STATE POST
// ============================================================

class PostState {
  final List<Post> posts;
  final bool isLoading;
  final bool isSaving;
  final String? errorText;
  final String? message;
  final bool isError;

  const PostState({
    this.posts = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorText,
    this.message,
    this.isError = false,
  });
}
