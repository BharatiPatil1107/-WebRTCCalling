// ignore_for_file: avoid_print

import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response; // Avoid conflict with Dio
import '../models/user_model.dart';
import 'dart:io';

class OdooService extends GetxService {
  late Dio _dio;
  final String baseUrl =
      'https://your-odoo-instance.com'; // Replace with actual Odoo URL
  String? sessionId;
  int? currentUserId;
  String? currentUserName;

  @override
  void onInit() {
    super.onInit();
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Interceptor to handle session ID
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (sessionId != null) {
            options.headers[HttpHeaders.cookieHeader] = 'session_id=$sessionId';
          }
          return handler.next(options);
        },
      ),
    );
  }

  Future<Map<String, dynamic>> login(
    String db,
    String username,
    String password,
  ) async {
    try {
      final response = await _dio.post(
        '/webrtc/login',
        data: {
          'params': {'db': db, 'username': username, 'password': password},
        },
      );

      if (response.data['result'] != null &&
          response.data['result']['success']) {
        final result = response.data['result'];
        sessionId = result['session_id'];
        currentUserId = result['user_id'];
        currentUserName = result['name'];
        return {'success': true, 'userId': currentUserId};
      }
      return {
        'success': false,
        'message': response.data['result']?['message'] ?? 'Login failed',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<List<UserModel>> getUsers() async {
    try {
      final response = await _dio.post('/webrtc/users', data: {'params': {}});
      if (response.data['result'] != null &&
          response.data['result']['success']) {
        final List usersJson = response.data['result']['users'];
        return usersJson.map((u) => UserModel.fromJson(u)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching users: $e');
      return [];
    }
  }

  Future<bool> saveCallLog({
    required int receiverId,
    required String type,
    required int duration,
    required String status,
  }) async {
    try {
      if (currentUserId == null) return false;

      final response = await _dio.post(
        '/webrtc/call/save',
        data: {
          'params': {
            'caller_id': currentUserId,
            'receiver_id': receiverId,
            'call_type': type,
            'duration': duration,
            'status': status,
            'start_time': DateTime.now().toUtc().toIso8601String(),
          },
        },
      );
      return response.data['result'] != null &&
          response.data['result']['success'];
    } catch (e) {
      print('Error saving call log: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getCallHistory() async {
    try {
      final response = await _dio.post(
        '/webrtc/call/history',
        data: {'params': {}},
      );
      if (response.data['result'] != null &&
          response.data['result']['success']) {
        return List<Map<String, dynamic>>.from(
          response.data['result']['history'],
        );
      }
      return [];
    } catch (e) {
      print('Error fetching history: $e');
      return [];
    }
  }
}
