import 'package:dio/dio.dart';
import '../core/api_client.dart';
import '../models/user_model.dart';

class AuthService {
  final ApiClient _apiClient;

  AuthService(this._apiClient);

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final token = (data['token'] ?? '').toString();
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      await _apiClient.saveSession(token: token, user: user);
      return user;
    } on DioException catch (e) {
      throw _apiClient.parseError(e);
    }
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final token = (data['token'] ?? '').toString();
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      await _apiClient.saveSession(token: token, user: user);
      return user;
    } on DioException catch (e) {
      throw _apiClient.parseError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _apiClient.dio.post('/logout');
    } on DioException catch (_) {
      // Tetap bersihkan sesi lokal meskipun token sudah expired/tidak valid
    } finally {
      await _apiClient.clearSession();
    }
  }

  Future<UserModel?> checkCurrentSession() async {
    final token = await _apiClient.getToken();
    if (token == null || token.isEmpty) return null;
    return _apiClient.getSavedUser();
  }
}