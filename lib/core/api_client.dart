import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';
import 'package:flutter/foundation.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  ApiException({
    required this.message,
    this.statusCode,
    this.errors,
  });

  @override
  String toString() => message;
}

class ApiClient {
  static const String _tokenKey = 'sanctum_token';
  static const String _userKey = 'auth_user';

  // For a USB-connected device, forward port 8000 with `adb reverse tcp:8000 tcp:8000`.
  // Override with --dart-define=API_BASE_URL=http://<IP_LAPTOP>:8000/api when using Wi-Fi.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  late final Dio dio;

  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (DioException error, handler) async {
          if (error.response?.statusCode == 401) {
            await clearSession();
          }
          handler.next(error);
        },
      ),
    );
  }

  Future<void> saveSession({
    required String token,
    required UserModel user,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: jsonEncode(user.toJson()));
  }

  Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  Future<UserModel?> getSavedUser() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return UserModel.fromJson(decoded);
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }

  ApiException parseError(DioException e) {
    debugPrint('=== DIO ERROR DETAIL ===');
    debugPrint('URL      : ${e.requestOptions.uri}');
    debugPrint('TYPE     : ${e.type}');
    debugPrint('STATUS   : ${e.response?.statusCode}');
    debugPrint('MESSAGE  : ${e.message}');
    debugPrint('ERROR    : ${e.error}');
    debugPrint('DATA     : ${e.response?.data}');
    debugPrint('========================');

    final response = e.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final message = (data['message'] ?? 'Terjadi kesalahan pada server').toString();
      final errors = data['errors'] is Map<String, dynamic>
          ? data['errors'] as Map<String, dynamic>
          : null;
      return ApiException(
        message: message,
        statusCode: statusCode,
        errors: errors,
      );
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.connectionError) {
      return ApiException(
        message: 'Gagal terhubung ke server Laravel. Pastikan server aktif dan Base URL benar.',
        statusCode: statusCode,
      );
    }

    return ApiException(
      message: e.message ?? 'Terjadi kesalahan jaringan',
      statusCode: statusCode,
    );
  }
}