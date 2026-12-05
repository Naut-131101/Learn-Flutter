import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';
import '../services/firestore_service.dart';

/// Quản lý danh sách nhà/khu và nhà đang chọn. Các màn hình lọc dữ liệu bằng [owns].
class BuildingProvider extends ChangeNotifier {
  final FirestoreService svc;
  List<Building> buildings = [];
  String? selectedId;
  bool loaded = false;
  bool _seeded = false;
  late final StreamSubscription _s;

  BuildingProvider(this.svc) {
    _s = svc.buildingsStream().listen((l) async {
      buildings = l;
      if (l.isEmpty && !_seeded) {
        _seeded = true;
        try {
          final id = await svc.addBuilding('Nhà trọ của tôi', '');
          await svc.migrateLegacy(id);
        } catch (_) {}
        return; // stream sẽ bắn lại với dữ liệu mới
      }
      if (l.isNotEmpty) {
        if (!_seeded) {
          _seeded = true;
          svc.migrateLegacy(l.first.id).catchError((_) {});
        }
        if (selectedId == null || !l.any((b) => b.id == selectedId)) {
          selectedId = await _savedId(l) ?? l.first.id;
        }
        loaded = true;
      }
      notifyListeners();
    });
  }

  Future<String?> _savedId(List<Building> l) async {
    try {
      final p = await SharedPreferences.getInstance();
      final id = p.getString('building');
      if (id != null && l.any((b) => b.id == id)) return id;
    } catch (_) {}
    return null;
  }

  Building? get current {
    for (final b in buildings) {
      if (b.id == selectedId) return b;
    }
    return buildings.isEmpty ? null : buildings.first;
  }

  String get currentId => selectedId ?? '';
  String get currentName => current?.name ?? 'Nhà trọ';
  String get firstId => buildings.isEmpty ? '' : buildings.first.id;

  /// Dữ liệu có thuộc nhà đang chọn không (dữ liệu cũ chưa có buildingId tính vào nhà đầu tiên).
  bool owns(String buildingId) =>
      buildingId == selectedId || (buildingId.isEmpty && selectedId == firstId);

  Future<void> select(String id) async {
    selectedId = id;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('building', id);
    } catch (_) {}
  }

  Future<void> add(String name, String address) async {
    final id = await svc.addBuilding(name, address);
    await select(id);
  }

  Future<void> update(Building b) => svc.updateBuilding(b);
  Future<void> delete(String id) => svc.deleteBuilding(id);

  @override
  void dispose() {
    _s.cancel();
    super.dispose();
  }
}
