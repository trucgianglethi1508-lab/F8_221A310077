import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:f8_tin_tuc/data/dich_vu_api.dart';
import 'package:f8_tin_tuc/models/bai_viet.dart';
import 'package:f8_tin_tuc/state/kho_bai_viet.dart';

void main() {
  test('BaiViet.fromJson handles mixed server types safely', () {
    final bv = BaiViet.fromJson({
      'id': '12',
      'userId': 3.0,
      'title': '  Tiêu đề tiếng Việt  ',
      'body': null,
    });
    expect(bv.id, 12);
    expect(bv.idTacGia, 3);
    expect(bv.tieuDe, 'Tiêu đề tiếng Việt');
    expect(bv.noiDung, '');
  });

  test('DichVuApi handles 200 UTF-8, 404, 500, SocketException and TimeoutException', () async {
    final okClient = MockClient((req) async => http.Response.bytes(
          utf8.encode(jsonEncode([
            {'id': 1, 'userId': 1, 'title': 'Tiếng Việt có dấu', 'body': 'Nội dung'},
          ])),
          200,
        ));
    final apiOk = DichVuApi(client: okClient);
    final list = await apiOk.layDanhSach();
    expect(list.length, 1);
    expect(list.first.tieuDe, 'Tiếng Việt có dấu');

    final api404 = DichVuApi(client: MockClient((_) async => http.Response('', 404)));
    expect(api404.layDanhSach(), throwsA(isA<LoiMang>().having((e) => e.thongDiep, 'msg', contains('404'))));

    final api500 = DichVuApi(client: MockClient((_) async => http.Response('', 502)));
    expect(api500.layDanhSach(), throwsA(isA<LoiMang>().having((e) => e.thongDiep, 'msg', contains('502'))));

    final apiNet = DichVuApi(client: MockClient((_) async => throw const SocketException('offline')));
    expect(apiNet.layDanhSach(), throwsA(isA<LoiMang>().having((e) => e.thongDiep, 'msg', contains('Không có kết nối mạng'))));

    final apiTimeout = DichVuApi(client: MockClient((_) async => throw TimeoutException('slow')));
    expect(apiTimeout.layDanhSach(), throwsA(isA<LoiMang>().having((e) => e.thongDiep, 'msg', contains('quá chậm'))));
  });

  test('KhoBaiViet filters locally and preserves old list on refresh error', () async {
    bool fail = false;
    final client = MockClient((req) async {
      if (fail) throw const SocketException('offline');
      return http.Response.bytes(
        utf8.encode(jsonEncode([
          {'id': 1, 'userId': 1, 'title': 'Flutter State', 'body': 'ChangeNotifier'},
          {'id': 2, 'userId': 1, 'title': 'Android SQLite', 'body': 'Room/SQLite'},
        ])),
        200,
      );
    });

    final kho = KhoBaiViet(api: DichVuApi(client: client));
    await kho.tai();
    expect(kho.trangThai, TrangThai.xong);
    expect(kho.tongSo, 2);

    kho.datTuKhoa('flutter');
    expect(kho.danhSach.length, 1);
    kho.datTuKhoa('');

    fail = true;
    await kho.tai(lamMoi: true);
    expect(kho.trangThai, TrangThai.xong);
    expect(kho.danhSach.length, 2);
    expect(kho.loi, contains('Không có kết nối mạng'));
  });
}
