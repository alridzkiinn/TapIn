import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiService {
  static const String customServerUrl = 'http://192.168.137.246:5000';

  static const String defaultIp = '192.168.137.246';
  static const int serverPort = 5000;

  static const String _envServerUrl = String.fromEnvironment('API_URL');

  static String _trimTrailingApi(String url) {
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (clean.endsWith('/api')) {
      clean = clean.substring(0, clean.length - 4);
    }
    return clean;
  }

  static String get _serverRoot {
    if (_envServerUrl.trim().isNotEmpty) {
      return _trimTrailingApi(_envServerUrl);
    }
    if (kIsWeb) {
      if (kDebugMode &&
          Uri.base.scheme == 'http' &&
          Uri.base.port != serverPort) {
        final host = Uri.base.host.isNotEmpty ? Uri.base.host : 'localhost';
        return 'http://$host:$serverPort';
      }
      final origin = Uri.base.origin;
      if (origin.isNotEmpty && origin != 'null') {
        return _trimTrailingApi(origin);
      }
      final host = Uri.base.host.isNotEmpty ? Uri.base.host : 'localhost';
      return 'http://$host:$serverPort';
    }
    return _trimTrailingApi(customServerUrl);
  }

  static String get baseUrl => '$_serverRoot/api';

  static String get imageUrl => '$_serverRoot/';

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    return {
      'statusCode': response.statusCode,
      'body': jsonDecode(response.body),
    };
  }

  static Future<List<dynamic>> getKaryawan() async {
    final response = await http.get(Uri.parse('$baseUrl/admin/karyawan'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['data'];
    }
    return [];
  }

  static Future<List<dynamic>> getRiwayatPresensi(int idKaryawan) async {
    final response = await http.get(
      Uri.parse('$baseUrl/presensi/riwayat/$idKaryawan'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['data'];
    }
    return [];
  }

  static Future<List<dynamic>> getAllPresensi() async {
    final response = await http.get(Uri.parse('$baseUrl/presensi/rekap'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['data'];
    }
    return [];
  }

  static Future<List<dynamic>> getAllIzin() async {
    final response = await http.get(Uri.parse('$baseUrl/izin'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['data'];
    }
    return [];
  }

  static Future<List<dynamic>> getJadwal() async {
    final response = await http.get(Uri.parse('$baseUrl/admin/jadwal'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['data'];
    }
    return [];
  }
}
