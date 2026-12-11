import 'dart:convert';

import 'public_demo.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

typedef Data = Map<String, dynamic>;

List<Data> rows(dynamic value) => (value as List).cast<Data>();

class ApiException implements Exception {
  const ApiException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

class Client {
  static const publicDemoEnabled =
      kIsWeb && bool.fromEnvironment('PRADOX_PUBLIC_DEMO');
  static const configured = String.fromEnvironment('API_BASE_URL');
  String get origin => configured.isNotEmpty
      ? configured
      : kIsWeb
      ? Uri.base.origin
      : 'http://10.0.2.2:8085';
  String? token;

  Future<Data> request(String method, String path, [Data? body]) async {
    if (publicDemoEnabled) {
      final result =
          jsonDecode(publicDemoRequest(method, path, jsonEncode(body ?? {})))
              as Data;
      final status = result['status'] as int;
      final value = result['data'] as Data;
      if (status >= 400) throw ApiException(status, value['detail'] as String);
      return value;
    }
    final request = http.Request(method, Uri.parse('$origin/api$path'));
    request.headers['Accept'] = 'application/json';
    if (token case final value?) {
      request.headers['Authorization'] = 'Bearer $value';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      final stream = await request.send().timeout(const Duration(seconds: 12));
      final response = await http.Response.fromStream(
        stream,
      ).timeout(const Duration(seconds: 12));
      final value = jsonDecode(utf8.decode(response.bodyBytes)) as Data;
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          value['detail'] as String? ?? 'La solicitud falló.',
        );
      }
      return value;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        503,
        'No hay conexión con PRADOX. Intenta de nuevo.',
      );
    }
  }

  Future<void> enter(String action, String email, String password) async {
    final data = await request('POST', '/auth/$action', {
      'email': email,
      'password': password,
    });
    token = data['token'] as String;
  }
}

class DeviceReminders {
  static const channel = MethodChannel('pradox/reminders');
  static bool get available =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> enable() async =>
      available ? await channel.invokeMethod<bool>('enable') ?? false : false;

  static Future<void> sync(Data dashboard) async {
    if (!available) return;
    final habits = rows(
      dashboard['habits'],
    ).where((habit) => habit['reminder'] != null);
    await channel.invokeMethod<void>('sync', {
      'zone': dashboard['zone'],
      'today': dashboard['today'],
      'habits': habits
          .map(
            (habit) => {
              'id': habit['id'],
              'title': habit['title'],
              'reminder': habit['reminder'],
              'weekdays': habit['weekdays'],
              'doneToday': habit['done_today'],
            },
          )
          .toList(),
    });
  }

  static Future<void> clear() async {
    if (available) await channel.invokeMethod<void>('clear');
  }
}
