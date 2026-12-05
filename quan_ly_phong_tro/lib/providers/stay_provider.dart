import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models.dart';
import '../services/billing.dart';
import '../services/firestore_service.dart';

class StayProvider extends ChangeNotifier {
  final FirestoreService svc;
  List<Stay> active = [];
  bool loaded = false;
  late final StreamSubscription _s;

  StayProvider(this.svc) {
    _s = svc.activeStaysStream().listen((l) {
      active = l;
      loaded = true;
      notifyListeners();
    }, onError: (_) {
      loaded = true;
      notifyListeners();
    });
  }

  Stay? byId(String? id) {
    if (id == null) return null;
    for (final s in active) {
      if (s.id == id) return s;
    }
    return null;
  }

  Stay? ofRoom(String roomId) {
    for (final s in active) {
      if (s.roomId == roomId) return s;
    }
    return null;
  }

  /// Các lượt thuê tháng sắp hết hợp đồng (≤ [days] ngày) hoặc đã hết.
  List<Stay> expiringSoon([int days = 30]) => active.where((s) {
        final d = Billing.contractDaysLeft(s);
        return d != null && d <= days;
      }).toList();

  Future<void> checkIn(String roomId, Stay s) => svc.checkIn(roomId, s);
  Future<void> addGuest(String stayId, Guest g) => svc.addGuest(stayId, g);
  Future<void> updateGuest(String stayId, Guest g) => svc.updateGuest(stayId, g);
  Future<void> removeGuest(String stayId, String gid) => svc.removeGuest(stayId, gid);
  Future<void> setRep(String stayId, String gid) => svc.setRep(stayId, gid);
  Future<void> setDeclared(String stayId, String? guestId, bool v) => svc.setDeclared(stayId, guestId, v);
  Future<void> updateInfo(String stayId,
          {required String plates, required int deposit, DateTime? contractEnd, String? handover}) =>
      svc.updateStayInfo(stayId, plates: plates, deposit: deposit, contractEnd: contractEnd, handover: handover);
  Future<void> checkOut(Stay s, DateTime end, {Invoice? invoice, int deduction = 0, int refund = 0}) =>
      svc.checkOut(s, end, invoice: invoice, deduction: deduction, refund: refund);

  @override
  void dispose() {
    _s.cancel();
    super.dispose();
  }
}
