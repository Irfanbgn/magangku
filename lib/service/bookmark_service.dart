
// lib/services/bookmark_service.dart
import 'package:dio/dio.dart';
import '../core/api_client.dart';
import '../models/bookmark_model.dart';

class BookmarkService {
  final ApiClient _apiClient;

  BookmarkService(this._apiClient);

  Future<List<BookmarkModel>> fetchBookmarks() async {
    try {
      final response = await _apiClient.dio.get('/bookmarks');
      final rawData = response.data;
      final list = rawData is Map<String, dynamic> && rawData['data'] is List
          ? rawData['data'] as List
          : (rawData as List);

      return list
          .map((item) => BookmarkModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _apiClient.parseError(e);
    }
  }

  Future<bool> toggleBookmark(int internshipId) async {
    try {
      final response = await _apiClient.dio.post(
        '/bookmarks/toggle',
        data: {'internship_id': internshipId},
      );
      final data = response.data as Map<String, dynamic>;
      return data['bookmarked'] == true;
    } on DioException catch (e) {
      throw _apiClient.parseError(e);
    }
  }
}