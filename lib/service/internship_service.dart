// lib/services/internship_service.dart
import 'package:dio/dio.dart';
import '../core/api_client.dart';
import '../models/internship_model.dart';

class InternshipService {
  final ApiClient _apiClient;

  InternshipService(this._apiClient);

  Future<List<InternshipModel>> fetchInternships({
    String? search,
    String? location,
    String? category,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }
      if (location != null && location.trim().isNotEmpty) {
        queryParams['location'] = location.trim();
      }
      if (category != null && category.trim().isNotEmpty) {
        queryParams['category'] = category.trim();
      }

      final response = await _apiClient.dio.get(
        '/internships',
        queryParameters: queryParams,
      );

      final rawData = response.data;
      final list = rawData is Map<String, dynamic> && rawData['data'] is List
          ? rawData['data'] as List
          : (rawData as List);

      return list
          .map((item) => InternshipModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _apiClient.parseError(e);
    }
  }

  Future<InternshipModel> createInternship(InternshipModel internship) async {
    try {
      final response = await _apiClient.dio.post(
        '/internships',
        data: internship.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      final item = data['data'] is Map<String, dynamic> ? data['data'] : data;
      return InternshipModel.fromJson(item as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _apiClient.parseError(e);
    }
  }

  Future<InternshipModel> updateInternship(int id, InternshipModel internship) async {
    try {
      final response = await _apiClient.dio.put(
        '/internships/$id',
        data: internship.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      final item = data['data'] is Map<String, dynamic> ? data['data'] : data;
      return InternshipModel.fromJson(item as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _apiClient.parseError(e);
    }
  }

  Future<void> deleteInternship(int id) async {
    try {
      await _apiClient.dio.delete('/internships/$id');
    } on DioException catch (e) {
      throw _apiClient.parseError(e);
    }
  }
}