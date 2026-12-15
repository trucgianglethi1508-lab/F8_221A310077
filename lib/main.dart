import 'package:flutter/material.dart';

import 'data/dich_vu_api.dart';
import 'models/bai_viet.dart';
import 'state/kho_bai_viet.dart';

const String mssv = '221a310077';

void main() => runApp(const UngDungTinTuc());

class UngDungTinTuc extends StatelessWidget {
  const UngDungTinTuc({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'F8 Tin tức – $mssv',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1C5D99)),
      home: const ManDanhSach(),
    );
  }
}

// =====================================================================
// Màn hình danh sách
// =====================================================================

class ManDanhSach extends StatefulWidget {
  const ManDanhSach({super.key});

  @override
  State<ManDanhSach> createState() => _ManDanhSachState();
}

class _ManDanhSachState extends State<ManDanhSach> {
  final KhoBaiViet _kho = KhoBaiViet();
  final TextEditingController _timCtl = TextEditingController();
  final ScrollController _cuonCtl = ScrollController();

  @override
  void initState() {
    super.initState();
    _kho.tai();
    _kho.addListener(_khiKhoDoi);
    _cuonCtl.addListener(_khiCuon);
  }

  void _khiCuon() {
    if (!_cuonCtl.hasClients) return;
    if (_cuonCtl.position.pixels >= _cuonCtl.position.maxScrollExtent - 200) {
      _kho.taiThem();
    }
  }

  void _khiKhoDoi() {
    if (_kho.loi.isNotEmpty && _kho.danhSach.isNotEmpty && mounted) {
      final tin = _kho.loi;
      _kho.xoaLoi();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(tin),
            action: SnackBarAction(label: 'Thử lại', onPressed: _kho.tai),
          ),
        );
    }
  }

  @override
  void dispose() {
    _cuonCtl.removeListener(_khiCuon);
    _cuonCtl.dispose();
    _kho.removeListener(_khiKhoDoi);
    _timCtl.dispose();
    _kho.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Bài viết – $mssv'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: SearchBar(
              controller: _timCtl,
              hintText: 'Lọc theo tiêu đề hoặc nội dung…',
              leading: const Icon(Icons.search),
              trailing: [
                ListenableBuilder(
                  listenable: _kho,
                  builder: (context, _) => _kho.tuKhoa.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _timCtl.clear();
                            _kho.datTuKhoa('');
                          },
                        ),
                ),
              ],
              onChanged: _kho.datTuKhoa,
            ),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _kho,
        builder: (context, _) {
          switch (_kho.trangThai) {
            case TrangThai.banDau:
            case TrangThai.dangTai:
              return const Center(child: CircularProgressIndicator());

            case TrangThai.loi:
              return _KhoiLoi(thongDiep: _kho.loi, onThuLai: _kho.tai);

            case TrangThai.xong:
              final ds = _kho.danhSach;
              if (ds.isEmpty) {
                return const _KhoiTrong(
                  chu: 'Không có bài viết nào khớp từ khóa.',
                );
              }
              final itemCount = ds.length + (_kho.dangTaiThem ? 1 : 0);
              return RefreshIndicator(
                onRefresh: () => _kho.tai(lamMoi: true),
                child: ListView.separated(
                  controller: _cuonCtl,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: itemCount,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    if (i >= ds.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final b = ds[i];
                    return ListTile(
                      leading: CircleAvatar(child: Text('${b.id}')),
                      title: Text(
                        b.tieuDe,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        b.noiDung,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ManChiTiet(baiViet: b),
                        ),
                      ),
                    );
                  },
                ),
              );
          }
        },
      ),
    );
  }
}

class _KhoiLoi extends StatelessWidget {
  final String thongDiep;
  final VoidCallback onThuLai;

  const _KhoiLoi({required this.thongDiep, required this.onThuLai});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off, size: 56, color: Theme.of(context).disabledColor),
            const SizedBox(height: 12),
            Text(thongDiep, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onThuLai,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}

class _KhoiTrong extends StatelessWidget {
  final String chu;

  const _KhoiTrong({required this.chu});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(chu, textAlign: TextAlign.center),
      ),
    );
  }
}

// =====================================================================
// Màn hình chi tiết — gọi thêm API lấy tác giả
// =====================================================================

class ManChiTiet extends StatefulWidget {
  final BaiViet baiViet;

  const ManChiTiet({super.key, required this.baiViet});

  @override
  State<ManChiTiet> createState() => _ManChiTietState();
}

class _ManChiTietState extends State<ManChiTiet> {
  final DichVuApi _api = DichVuApi();
  late final Future<TacGia> _tacGia;

  @override
  void initState() {
    super.initState();
    _tacGia = _api.layTacGia(widget.baiViet.idTacGia);
  }

  @override
  void dispose() {
    _api.dong();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.baiViet;
    return Scaffold(
      appBar: AppBar(
        title: Text('Bài #${b.id}'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(b.tieuDe, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          FutureBuilder<TacGia>(
            future: _tacGia,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('Đang lấy thông tin tác giả…'),
                  ],
                );
              }
              if (snap.hasError) {
                return Text(
                  'Không lấy được tác giả: ${snap.error}',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                );
              }
              final tg = snap.data!;
              return Row(
                children: [
                  const Icon(Icons.person_outline, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text('${tg.ten}  ·  ${tg.email}')),
                ],
              );
            },
          ),
          const Divider(height: 32),
          Text(b.noiDung, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
