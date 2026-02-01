import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';
import '../models/user.dart';

class AuthService {
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));

  Future<bool> login(String email) async {
    try {
      final response = await _dio.post('/user/login', data: {'email': email});
      return response.statusCode == 200;
    } on DioException catch (e) {
      if (e.response != null) {
        print('Login error data: ${e.response?.data}');
        final message = e.response?.data['message'] ?? e.message;
        throw Exception(message);
      }
      print('Login error: $e');
      throw Exception('Connection failed or Server Error');
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }

  Future<bool> register(String username, String email) async {
    try {
      final response = await _dio.post(
        '/user/register',
        data: {'username': username, 'email': email},
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } on DioException catch (e) {
      if (e.response != null) {
        print('Register error data: ${e.response?.data}');
        final message = e.response?.data['message'] ?? e.message;
        throw Exception(message);
      }
      print('Register error: $e');
      throw Exception('Connection failed or Server Error');
    } catch (e) {
      print('Register error: $e');
      throw e;
    }
  }

  Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    try {
      final response = await _dio.post(
        '/user/verify-otp',
        data: {'email': email, 'otp': otp},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        print('Verify OTP Response: $data');
        final token = data['token'];
        User user;

        // Check for XMPP credentials in response
        final xmppData = data['xmpp_user'];
        String? xmppPassword;
        String? xmppJid;

        if (xmppData != null) {
          xmppPassword = xmppData['password'];
          xmppJid = xmppData['xmpp_jid'];
        }

        if (data['user'] != null) {
          user = User.fromJson(data['user']);
        } else {
          // Fallback: Create user from email if missing in response
          print(
            'User object missing in response, creating fallback from email',
          );
          final name = email.split('@')[0];
          user = User(
            id: 'temp-id',
            email: email,
            name: name,
            username: name,
            xmppPassword: xmppPassword,
            xmppJid: xmppJid,
          );
        }

        // If user was parsed from data['user'] but needed xmppPassword/JID injected
        if ((user.xmppPassword == null && xmppPassword != null) ||
            (user.xmppJid == null && xmppJid != null)) {
          user = User(
            id: user.id,
            email: user.email,
            name: user.name,
            username: user.username,
            xmppPassword: user.xmppPassword ?? xmppPassword,
            xmppJid: user.xmppJid ?? xmppJid,
          );
        }

        await _saveAuthData(token, user);
        return {'token': token, 'user': user};
      } else {
        throw Exception('Failed to verify OTP');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        print('Verify OTP error data: ${e.response?.data}');
        final message = e.response?.data['message'] ?? e.message;
        throw Exception(message);
      }
      print('Verify OTP error: $e');
      throw Exception('Connection failed or Server Error');
    } catch (e) {
      print('Verify OTP error: $e');
      throw e;
    }
  }

  Future<bool> resendOtp(String email) async {
    try {
      final response = await _dio.post(
        '/user/send_otp',
        data: {'email': email},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Resend OTP error: $e');
      throw e;
    }
  }

  Future<Map<String, dynamic>> searchUser(String username) async {
    try {
      final token = await getToken();
      final response = await _dio.post(
        '/user/search_user',
        data: {'username': username},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        print('Search User Response: ${response.data}');

        // Handle if response is a List (e.g. empty list [])
        if (response.data is List) {
          return {'users': <User>[], 'message': 'No users found'};
        }

        final message = response.data['message'] as String? ?? 'User found';
        final userData = response.data['user'];
        final List<User> users = [];

        if (userData is List) {
          users.addAll(userData.map((e) => User.fromJson(e)).toList());
        } else if (userData is Map<String, dynamic>) {
          users.add(User.fromJson(userData));
        } else if (userData != null) {
          // Fallback if generic Map or dynamic
          try {
            users.add(User.fromJson(userData as Map<String, dynamic>));
          } catch (e) {
            print("Error parsing user data: $e");
          }
        }

        return {'users': users, 'message': message};
      }
      return {'users': <User>[], 'message': 'Unexpected response'};
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 400) {
        final message = e.response?.data['message'] ?? 'User not found';
        return {'users': <User>[], 'message': message};
      }
      print('Search user error: $e');
      return {'users': <User>[], 'message': 'Connection error'};
    } catch (e) {
      print('Search user error: $e');
      return {'users': <User>[], 'message': 'An error occurred'};
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Start Persistence Methods

  Future<void> _saveAuthData(String token, User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      await prefs.setString('user', jsonEncode(user.toJson()));
      await prefs.setString('userId', user.id);
    } catch (e) {
      print('Error saving auth data: $e');
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<User?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) {
      try {
        return User.fromJson(jsonDecode(userStr));
      } catch (e) {
        print('Error parsing saved user: $e');
        return null;
      }
    }
    return null;
  }
}
