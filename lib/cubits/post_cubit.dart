import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/post.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../services/local_database.dart';
import 'post_state.dart';

// ============================================================
// POST CUBIT (CRUD ARTIKEL)
// ============================================================

class PostCubit extends Cubit<PostState> {
  final ApiService api;

  PostCubit(this.api) : super(const PostState());

  /// READ: mengambil semua artikel.
  Future<void> loadPosts() async {
    final cached = await LocalDatabase.instance.getCachedPosts();
    final cachedPosts = cached.map(Post.fromMap).toList();
    emit(PostState(posts: cachedPosts.isNotEmpty ? cachedPosts : state.posts, isLoading: true));
    await syncPosts();
  }

  Future<void> syncPosts() async {
    try {
      final posts = await api.getPosts();
      await LocalDatabase.instance.cachePosts(posts.map((p) => p.toMap()).toList());
      await LocalDatabase.instance.setSetting('last_sync', DateTime.now().toIso8601String());
      emit(PostState(posts: posts));
    } on ApiException catch (e) {
      emit(PostState(posts: state.posts, errorText: state.posts.isEmpty ? e.message : null, message: state.posts.isNotEmpty ? 'Mode offline: menampilkan cache lokal' : null));
    }
  }

  /// READ: mengambil detail artikel.
  Future<void> loadPostDetail(int id) async {
    try {
      final post = await api.getPost(id);

      emit(PostState(posts: _replacePost(post)));
    } on ApiException catch (e) {
      emit(PostState(posts: state.posts, message: e.message, isError: true));
    }
  }

  /// CREATE: menambahkan artikel.
  Future<bool> createPost(
    String title,
    String content, {
    UploadFile? file,
  }) async {
    emit(PostState(posts: state.posts, isSaving: true));

    try {
      final newPost = await api.createPost(title, content, file: file);

      final updatedPosts = [newPost, ...state.posts];
      await LocalDatabase.instance.cachePosts(updatedPosts.map((p) => p.toMap()).toList());
      emit(
        PostState(
          posts: updatedPosts,
          message: 'Post berhasil diterbitkan',
        ),
      );

      return true;
    } on ApiException catch (e) {
      emit(PostState(posts: state.posts, message: e.message, isError: true));

      return false;
    }
  }

  /// UPDATE: mengubah artikel.
  Future<bool> updatePost(
    int id,
    String title,
    String content, {
    UploadFile? file,
    bool removeFile = false,
  }) async {
    emit(PostState(posts: state.posts, isSaving: true));

    try {
      final updated = await api.updatePost(
        id,
        title,
        content,
        file: file,
        removeFile: removeFile,
      );

      final updatedPosts = _replacePost(updated);
      await LocalDatabase.instance.cachePosts(updatedPosts.map((p) => p.toMap()).toList());
      emit(
        PostState(
          posts: updatedPosts,
          message: 'Post berhasil diubah',
        ),
      );

      return true;
    } on ApiException catch (e) {
      emit(PostState(posts: state.posts, message: e.message, isError: true));

      return false;
    }
  }

  /// DELETE: menghapus artikel.
  Future<bool> deletePost(int id) async {
    emit(PostState(posts: state.posts, isSaving: true));

    try {
      await api.deletePost(id);

      final updatedPosts = state.posts.where((p) => p.id != id).toList();
      await LocalDatabase.instance.cachePosts(updatedPosts.map((p) => p.toMap()).toList());
      emit(
        PostState(
          posts: updatedPosts,
          message: 'Post berhasil dihapus',
        ),
      );

      return true;
    } on ApiException catch (e) {
      emit(PostState(posts: state.posts, message: e.message, isError: true));

      return false;
    }
  }

  /// Mengganti artikel lama dengan versi terbaru.
  List<Post> _replacePost(Post newPost) {
    return state.posts.map((p) => p.id == newPost.id ? newPost : p).toList();
  }
}
