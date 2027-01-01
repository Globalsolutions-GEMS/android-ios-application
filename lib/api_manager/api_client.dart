import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  // static String get baseUrl {
  //   if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;

  //   // This is the development machine's Wi-Fi address for physical Android devices.
  //   if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
  //     //  return 'http://192.168.31.114:8080';
  //     // return 'http://192.168.31.56:8080';
  //   }
  //   return 'http://localhost:8080';
  // }
  
  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;

    //  Live server URL
    // return 'https://backsuite360.globsolutions.in';
    return 'https://erpbe.globsolutions.in';
  }

  static const Duration _timeout = Duration(seconds: 10);

  final http.Client _client;

  Future<Response> postData(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async {
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};

      if (authenticated) {
        final preferences = await SharedPreferences.getInstance();
        final token = preferences.getString('auth_token') ?? '';

        if (token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
        }
      }

      final response = await _client
          .post(
            Uri.parse('$baseUrl$path'),
            headers: headers,
            body: jsonEncode(body ?? const <String, dynamic>{}),
          )
          .timeout(_timeout);

      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Request failed: $error');
    }
  }

  /// Authenticated GET. Sends the saved login token as a Bearer header.
  /// Dashboard endpoints return whole-institute lists, so the timeout is longer
  /// than the one used for login.
  Future<Response> getData(
    String path, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';
      final response = await _client
          .get(
            Uri.parse('$baseUrl$path'),
            headers: {
              'Content-Type': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(timeout);
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Request failed: $error');
    }
  }

  Response _toResponse(http.Response response) {
    dynamic body = response.body;
    try {
      body = jsonDecode(response.body);
    } on FormatException {
      // Keep non-JSON error bodies available to the caller.
    }
    return Response(
      body: body,
      bodyString: response.body,
      headers: response.headers,
      statusCode: response.statusCode,
      statusText: response.reasonPhrase ?? '',
    );
  }

  Response _networkFailure(String message) => Response(
    body: {'message': message},
    bodyString: message,
    headers: const {},
    statusCode: 1,
    statusText: message,
  );

  Future<void> saveLoginTokens({
    required String token,
    required String refreshToken,
    int? userId,
    String? userName,
    String? lastLoginTime,
    String? instituteName,
    String? instituteAddress,
    int? roleId,
    int? instituteId,
    int? studentId,
    int? courseId,
    int? academicSessionId,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    for (final key in const [
      'user_id',
      'user_name',
      'last_login_time',
      'institute_name',
      'institute_address',
      'role_id',
      'institute_id',
      'student_id',
      'course_id',
      'academic_session_id',
    ]) {
      await preferences.remove(key);
    }
    await preferences.setString('auth_token', token);
    await preferences.setString('refresh_token', refreshToken);
    if (userId != null) {
      await preferences.setInt('user_id', userId);
    }
    if (userName != null) {
      await preferences.setString('user_name', userName);
    }
    if (lastLoginTime != null) {
      await preferences.setString('last_login_time', lastLoginTime);
    }
    if (instituteName != null) {
      await preferences.setString('institute_name', instituteName);
    }
    if (instituteAddress != null) {
      await preferences.setString('institute_address', instituteAddress);
    }
    if (roleId != null) {
      await preferences.setInt('role_id', roleId);
    }
    if (instituteId != null) {
      await preferences.setInt('institute_id', instituteId);
    }
    if (studentId != null) {
      await preferences.setInt('student_id', studentId);
    }
    if (courseId != null) {
      await preferences.setInt('course_id', courseId);
    }
    if (academicSessionId != null) {
      await preferences.setInt('academic_session_id', academicSessionId);
    }
  }

  /// Authenticated PUT. Sends the saved login token as a Bearer header.
  Future<Response> putData(String path, {Map<String, dynamic>? body}) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';
      final response = await _client
          .put(
            Uri.parse('$baseUrl$path'),
            headers: {
              'Content-Type': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body ?? const <String, dynamic>{}),
          )
          .timeout(const Duration(seconds: 30));
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Request failed: $error');
    }
  }

    Future<Response> patchData(String path, {Map<String, dynamic>? body}) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';
      final response = await _client
          .patch(
            Uri.parse('$baseUrl$path'),
            headers: {
              'Content-Type': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body ?? const <String, dynamic>{}),
          )
          .timeout(const Duration(seconds: 30));
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Request failed: $error');
    }
  }

  /// Authenticated POST. Sends the saved login token as a Bearer header.
  Future<Response> postAuthData(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';
      final response = await _client
          .post(
            Uri.parse('$baseUrl$path'),
            headers: {
              'Content-Type': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body ?? const <String, dynamic>{}),
          )
          .timeout(const Duration(seconds: 30));
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Request failed: $error');
    }
  }

  /// Authenticated DELETE. Sends the saved login token as a Bearer header.
  Future<Response> deleteData(String path) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';
      final response = await _client
          .delete(
            Uri.parse('$baseUrl$path'),
            headers: {
              'Content-Type': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 30));
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Request failed: $error');
    }
  }

  /// Upload profile image using multipart/form-data
  Future<Response> uploadProfileImage(File imageFile) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl${ApiEndPoints.changeProfile}'),
      );

      // Add authorization header
      if (token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // Add the file
      final file = await http.MultipartFile.fromPath('file', imageFile.path);
      request.files.add(file);

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final response = await http.Response.fromStream(streamedResponse);
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Upload failed: $error');
    }
  }

  /// Authenticated multipart request (POST or PUT).
  /// Sends [json] as a text field [jsonField] plus an optional file.
  /// When [jsonAsBlob] is true the JSON is sent as a file part named
  /// [jsonField] with filename "blob" and Content-Type application/json
  /// (the format the web app uses for announcement create/update).
  Future<Response> sendMultipart(
    String method,
    String path, {
    required String jsonField,
    required Map<String, dynamic> json,
    String fileField = 'attachment',
    File? file,
    bool jsonAsBlob = false,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';

      final request = http.MultipartRequest(method, Uri.parse('$baseUrl$path'));
      if (token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (jsonAsBlob) {
        request.files.add(
          http.MultipartFile.fromBytes(
            jsonField,
            utf8.encode(jsonEncode(json)),
            filename: 'blob',
            contentType: MediaType('application', 'json'),
          ),
        );
      } else {
        request.fields[jsonField] = jsonEncode(json);
      }
      if (file != null) {
        request.files.add(
          await http.MultipartFile.fromPath(fileField, file.path),
        );
      }

      final streamed = await request.send().timeout(
        const Duration(seconds: 60),
      );
      final response = await http.Response.fromStream(streamed);
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Upload failed: $error');
    }
  }

  /// Authenticated multipart POST: a JSON part plus any number of files
  /// (discussion replies send a `data` blob and many `attachments`).
  Future<Response> sendMultipartFiles(
    String path, {
    required Map<String, dynamic> json,
    List<File> files = const [],
    String jsonField = 'data',
    String fileField = 'attachments',
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';

      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
      if (token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.files.add(
        http.MultipartFile.fromBytes(
          jsonField,
          utf8.encode(jsonEncode(json)),
          filename: 'blob',
          contentType: MediaType('application', 'json'),
        ),
      );
      for (final file in files) {
        request.files.add(
          await http.MultipartFile.fromPath(fileField, file.path),
        );
      }

      final streamed = await request.send().timeout(
        const Duration(seconds: 60),
      );
      final response = await http.Response.fromStream(streamed);
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Upload failed: $error');
    }
  }

  /// Authenticated multipart upload that sends only the file field
  /// (no JSON text field), e.g. teaching plan bulk upload.
  Future<Response> uploadFile(
    String path, {
    required String fileField,
    required File file,
    Map<String, String>? fields,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';

      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
      if (token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (fields != null) request.fields.addAll(fields);
      request.files.add(
        await http.MultipartFile.fromPath(fileField, file.path),
      );

      final streamed = await request.send().timeout(
        const Duration(seconds: 60),
      );
      final response = await http.Response.fromStream(streamed);
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Upload failed: $error');
    }
  }

  /// Authenticated POST with a JSON list body (e.g. [1, 2, 3]).
  Future<Response> postAuthList(String path, List<dynamic> body) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('auth_token') ?? '';
      final response = await _client
          .post(
            Uri.parse('$baseUrl$path'),
            headers: {
              'Content-Type': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      return _toResponse(response);
    } on TimeoutException {
      return _networkFailure('Request timed out. Please try again.');
    } on http.ClientException catch (error) {
      return _networkFailure('Unable to reach the server: ${error.message}');
    } catch (error) {
      return _networkFailure('Request failed: $error');
    }
  }

  /// Authenticated file download. Returns the file bytes or throws.
  Future<Uint8List> downloadBytes(
    String path, {
    Map<String, String>? query,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('auth_token') ?? '';
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    try {
      final response = await _client
          .get(
            uri,
            headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 60));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Download failed (${response.statusCode}).');
      }
      return response.bodyBytes;
    } on TimeoutException {
      throw Exception('Download timed out. Please try again.');
    }
  }
}
