import 'package:flutter/foundation.dart';

import '../data/dich_vu_api.dart';
import '../models/bai_viet.dart';

enum TrangThai { banDau, dangTai, xong, loi }

class KhoBaiViet extends ChangeNotifier {
  static const int _kichThuocTrang = 20;

  final DichVuApi _api;

  KhoBaiViet({DichVuApi? api}) : _api = api ?? DichVuApi();

  TrangThai _trangThai = TrangThai.banDau;
  List<BaiViet> _tatCa = const [];
  String _loi = '';
  String _tuKhoa = '';
  bool _dangTaiThem = false;
  bool _conDuLieu = true;

  TrangThai get trangThai => _trangThai;
  String get loi => _loi;
  String get tuKhoa => _tuKhoa;
  bool get dangTaiThem => _dangTaiThem;
  bool get conDuLieu => _conDuLieu;

  List<BaiViet> get danhSach {
    if (_tuKhoa.trim().isEmpty) return _tatCa;
    final k = _tuKhoa.toLowerCase();
    return _tatCa
        .where((b) =>
            b.tieuDe.toLowerCase().contains(k) ||
            b.noiDung.toLowerCase().contains(k))
        .toList();
  }

  int get tongSo => _tatCa.length;

  Future<void> tai({bool lamMoi = false}) async {
    if (_trangThai == TrangThai.dangTai) return;

    if (!lamMoi) {
      _trangThai = TrangThai.dangTai;
      notifyListeners();
    }

    try {
      final kq = await _api.layDanhSach(batDau: 0, soLuong: _kichThuocTrang);
      _tatCa = kq;
      _conDuLieu = kq.length == _kichThuocTrang;
      _loi = '';
      _trangThai = TrangThai.xong;
    } on LoiMang catch (e) {
      _loi = e.thongDiep;
      _trangThai = _tatCa.isEmpty ? TrangThai.loi : TrangThai.xong;
    } catch (e) {
      _loi = 'Lỗi không lường trước: $e';
      _trangThai = _tatCa.isEmpty ? TrangThai.loi : TrangThai.xong;
    }
    notifyListeners();
  }

  /// Nâng cao: Phân trang khi cuộn tới cuối danh sách.
  Future<void> taiThem() async {
    if (_trangThai != TrangThai.xong || _dangTaiThem || !_conDuLieu) return;
    if (_tuKhoa.trim().isNotEmpty) return;

    _dangTaiThem = true;
    notifyListeners();

    try {
      final them = await _api.layDanhSach(
        batDau: _tatCa.length,
        soLuong: _kichThuocTrang,
      );
      if (them.length < _kichThuocTrang) _conDuLieu = false;
      _tatCa = [..._tatCa, ...them];
      _loi = '';
    } on LoiMang catch (e) {
      _loi = e.thongDiep;
    } catch (e) {
      _loi = 'Lỗi không lường trước: $e';
    } finally {
      _dangTaiThem = false;
      notifyListeners();
    }
  }

  void datTuKhoa(String v) {
    if (v == _tuKhoa) return;
    _tuKhoa = v;
    notifyListeners();
  }

  void xoaLoi() {
    if (_loi.isEmpty) return;
    _loi = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _api.dong();
    super.dispose();
  }
}
