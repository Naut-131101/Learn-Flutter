import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models.dart';
import '../services/firestore_service.dart';

class RoomProvider extends ChangeNotifier {
  final FirestoreService svc;
  List<Room> rooms = [];
  Map<String, Pricing> prices = Map.of(defaultPricing);
  bool loaded = false;
  String? error;
  late final StreamSubscription _s1, _s2;

  RoomProvider(this.svc) {
    _s1 = svc.roomsStream().listen((l) {
      rooms = l;
      loaded = true;
      notifyListeners();
    }, onError: (e) {
      error = e.toString();
      loaded = true;
      notifyListeners();
    });
    _s2 = svc.pricesStream().listen((m) {
      prices = m;
      notifyListeners();
    });
  }

  Room? byId(String id) {
    for (final r in rooms) {
      if (r.id == id) return r;
    }
    return null;
  }

  int count(String status) => rooms.where((r) => r.status == status).length;
  /// Giá hiệu lực của phòng = giá riêng của phòng, nếu không có thì giá theo loại phòng.
  Pricing priceOf(Room r) => r.priceFrom(prices[r.bedType] ?? defaultPricing[r.bedType]!);

  Future<void> save(Room r) => svc.saveRoom(r);
  Future<void> delete(String id) => svc.deleteRoom(id);
  Future<void> markClean(String id) => svc.markClean(id);
  Future<void> savePrices(Map<String, Pricing> m) => svc.savePrices(m);

  @override
  void dispose() {
    _s1.cancel();
    _s2.cancel();
    super.dispose();
  }
}
