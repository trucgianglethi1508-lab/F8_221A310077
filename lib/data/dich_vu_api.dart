import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/bai_viet.dart';

class LoiMang implements Exception {
  final String thongDiep;
  const LoiMang(this.thongDiep);

  @override
  String toString() => thongDiep;
}

class DichVuApi {
  static const String _goc = 'https://jsonplaceholder.typicode.com';
  static const Duration _hanCho = Duration(seconds: 15);

  final http.Client _client;

  DichVuApi({http.Client? client}) : _client = client ?? http.Client();

  /// Nâng cao: Hỗ trợ phân trang qua _start và _limit.
  Future<List<BaiViet>> layDanhSach({int batDau = 0, int soLuong = 20}) async {
    final uri = Uri.parse('$_goc/posts').replace(
      queryParameters: {
        '_start': '$batDau',
        '_limit': '$soLuong',
      },
    );

    final body = await _get(uri);
    final ds = jsonDecode(body);
    if (ds is! List) {
      throw const LoiMang('Máy chủ trả về dữ liệu không đúng định dạng');
    }
    return ds
        .whereType<Map<String, dynamic>>()
        .map(BaiViet.fromJson)
        .toList();
  }

  Future<TacGia> layTacGia(int id) async {
    final body = await _get(Uri.parse('$_goc/users/$id'));
    final m = jsonDecode(body);
    if (m is! Map<String, dynamic>) {
      throw const LoiMang('Không đọc được thông tin tác giả');
    }
    return TacGia.fromJson(m);
  }

  Future<String> _get(Uri uri) async {
    http.Response res;
    try {
      res = await _client.get(uri).timeout(_hanCho);
    } on SocketException {
      throw const LoiMang('Không có kết nối mạng. Kiểm tra Wi-Fi hoặc 4G.');
    } on TimeoutException {
      throw const LoiMang('Máy chủ phản hồi quá chậm. Thử lại sau.');
    } on http.ClientException catch (e) {
      throw LoiMang('Lỗi kết nối: ${e.message}');
    }

    if (res.statusCode == 404) {
      throw const LoiMang('Không tìm thấy dữ liệu (404)');
    }
    if (res.statusCode >= 500) {
      throw LoiMang('Máy chủ đang lỗi (${res.statusCode}). Thử lại sau.');
    }
    if (res.statusCode != 200) {
      throw LoiMang('Yêu cầu thất bại (mã ${res.statusCode})');
    }

    return utf8.decode(res.bodyBytes);
  }

  void dong() => _client.close();
}
