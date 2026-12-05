import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';
import '../utils.dart';

/// Mọi truy cập Firestore nằm ở đây. Dữ liệu mỗi tài khoản nằm dưới users/{uid}/...
class FirestoreService {
  final String uid;
  FirestoreService(this.uid);

  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> _col(String n) =>
      _db.collection('users').doc(uid).collection(n);
  DocumentReference<Map<String, dynamic>> get _prices => _col('settings').doc('prices');
  DocumentReference<Map<String, dynamic>> get _rates => _col('settings').doc('rates');
  DocumentReference<Map<String, dynamic>> get _meta => _col('settings').doc('meta');

  // ---------- STREAMS (realtime) ----------
  Stream<List<Building>> buildingsStream() => _col('buildings').snapshots().map((s) {
        final l = s.docs.map(Building.fromDoc).toList();
        l.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return l;
      });

  Stream<List<Room>> roomsStream() => _col('rooms').snapshots().map((s) {
        final l = s.docs.map(Room.fromDoc).toList();
        l.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return l;
      });

  Stream<List<Stay>> activeStaysStream() =>
      _col('stays').where('status', isEqualTo: 'active').snapshots().map((s) {
        final l = s.docs.map(Stay.fromDoc).toList();
        l.sort((a, b) => a.roomName.compareTo(b.roomName));
        return l;
      });

  Stream<List<Invoice>> invoicesStream() => _col('invoices').snapshots().map((s) {
        final l = s.docs.map(Invoice.fromDoc).toList();
        l.sort((a, b) => b.dueDate.compareTo(a.dueDate));
        return l;
      });

  Stream<List<Expense>> expensesStream() => _col('expenses').snapshots().map((s) {
        final l = s.docs.map(Expense.fromDoc).toList();
        l.sort((a, b) => b.date.compareTo(a.date));
        return l;
      });

  Stream<List<Issue>> issuesStream() => _col('issues').snapshots().map((s) {
        final l = s.docs.map(Issue.fromDoc).toList();
        l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return l;
      });

  Stream<Map<String, Pricing>> pricesStream() => _prices.snapshots().map((d) {
        final m = d.data() ?? {};
        return {
          for (final b in bedTypes)
            b.key: Pricing.fromMap(
                Map<String, dynamic>.from((m[b.key] as Map?) ?? {}), defaultPricing[b.key]!),
        };
      });

  Stream<Rates> ratesStream() => _rates.snapshots().map((d) => Rates.fromMap(d.data() ?? {}));

  // ---------- NHÀ / KHU ----------
  Future<String> addBuilding(String name, String address) async {
    final r = await _col('buildings').add(Building(name: name, address: address).toMap());
    return r.id;
  }

  Future<void> updateBuilding(Building b) =>
      _col('buildings').doc(b.id).update(b.toMap());

  Future<void> deleteBuilding(String id) => _col('buildings').doc(id).delete();

  /// Dữ liệu cũ (chưa có buildingId) được gán vào nhà đầu tiên, chỉ chạy 1 lần.
  Future<void> migrateLegacy(String buildingId) async {
    final meta = await _meta.get();
    if (meta.data()?['migratedBuildings'] == true) return;
    for (final name in ['rooms', 'stays', 'invoices']) {
      final q = await _col(name).get();
      final batch = _db.batch();
      var n = 0;
      for (final d in q.docs) {
        final b = d.data()['buildingId'];
        if (b == null || b == '') {
          batch.update(d.reference, {'buildingId': buildingId});
          n++;
        }
      }
      if (n > 0) await batch.commit();
    }
    await _meta.set({'migratedBuildings': true}, SetOptions(merge: true));
  }

  // ---------- PHÒNG ----------
  Future<void> saveRoom(Room r) async {
    final dup = await _col('rooms').where('name', isEqualTo: r.name).get();
    if (dup.docs.any((d) => d.id != r.id && (d.data()['buildingId'] ?? '') == r.buildingId)) {
      throw AppException('Tên phòng "${r.name}" đã tồn tại trong nhà này');
    }
    if (r.id.isEmpty) {
      await _col('rooms').add(r.toMap());
    } else {
      await _col('rooms').doc(r.id).update({
        'name': r.name,
        'bedType': r.bedType,
        'floor': r.floor,
        'ovMonth': r.ovMonth,
        'ovDay': r.ovDay,
        'ovHourFirst': r.ovHourFirst,
        'ovHourNext': r.ovHourNext,
      });
    }
  }

  Future<void> deleteRoom(String id) async {
    final d = await _col('rooms').doc(id).get();
    if ((d.data()?['status'] ?? 'empty') == 'occupied') {
      throw AppException('Phòng đang có khách, không thể xóa');
    }
    await _col('rooms').doc(id).delete();
  }

  Future<void> markClean(String roomId) =>
      _col('rooms').doc(roomId).update({'status': 'empty'});

  // ---------- NHẬN PHÒNG (transaction) ----------
  Future<void> checkIn(String roomId, Stay stay) async {
    final roomRef = _col('rooms').doc(roomId);
    final stayRef = _col('stays').doc();
    await _db.runTransaction((tx) async {
      final room = await tx.get(roomRef);
      final st = room.data()?['status'] ?? 'empty';
      if (st == 'occupied') throw AppException('Phòng đã có khách');
      if (st == 'dirty') throw AppException('Phòng chưa dọn, hãy bấm "Đã dọn xong" trước');
      tx.set(stayRef, stay.toMap());
      tx.update(roomRef, {'status': 'occupied', 'currentStayId': stayRef.id});
    });
  }

  // ---------- KHÁCH TRONG LƯỢT THUÊ ----------
  Future<void> _mutateGuests(String stayId, List<Guest> Function(Stay s) f) async {
    final ref = _col('stays').doc(stayId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final s = Stay.fromDoc(snap);
      if (!s.isActive) throw AppException('Lượt thuê đã kết thúc');
      var list = f(s);
      if (list.isNotEmpty && !list.any((g) => g.isRep)) {
        list = [list.first.copyWith(isRep: true), ...list.skip(1)];
      }
      tx.update(ref, {'guests': list.map((g) => g.toMap()).toList()});
    });
  }

  Future<void> addGuest(String stayId, Guest g) => _mutateGuests(stayId, (s) {
        if (s.guests.length >= s.capacity) {
          throw AppException('Phòng đã đủ ${s.capacity} khách (sức chứa tối đa)');
        }
        return [...s.guests, g];
      });

  Future<void> updateGuest(String stayId, Guest g) => _mutateGuests(
      stayId,
      (s) => s.guests
          .map((x) => x.id == g.id ? g.copyWith(isRep: x.isRep, declared: x.declared) : x)
          .toList());

  Future<void> removeGuest(String stayId, String guestId) => _mutateGuests(stayId, (s) {
        if (s.guests.length <= 1) throw AppException('Phải còn ít nhất 1 khách. Hãy dùng "Trả phòng".');
        return s.guests.where((g) => g.id != guestId).toList();
      });

  Future<void> setRep(String stayId, String guestId) => _mutateGuests(
      stayId, (s) => s.guests.map((g) => g.copyWith(isRep: g.id == guestId)).toList());

  /// Đánh dấu đã/chưa thông báo lưu trú. guestId = null: áp dụng cho tất cả khách của lượt thuê.
  Future<void> setDeclared(String stayId, String? guestId, bool v) => _mutateGuests(
      stayId,
      (s) => s.guests
          .map((g) => guestId == null || g.id == guestId ? g.copyWith(declared: v) : g)
          .toList());

  Future<void> updateStayInfo(String stayId,
      {required String plates, required int deposit, DateTime? contractEnd, String? handover}) {
    return _col('stays').doc(stayId).update({
      'plates': plates,
      'deposit': deposit,
      'contractEnd': contractEnd == null ? null : Timestamp.fromDate(contractEnd),
      if (handover != null) 'handover': handover,
    });
  }

  // ---------- TRẢ PHÒNG (transaction) ----------
  Future<void> checkOut(Stay stay, DateTime endAt,
      {Invoice? invoice, int deduction = 0, int refund = 0}) async {
    final stayRef = _col('stays').doc(stay.id);
    final roomRef = _col('rooms').doc(stay.roomId);
    final invRef = _col('invoices').doc();
    await _db.runTransaction((tx) async {
      final snap = await tx.get(stayRef);
      if ((snap.data()?['status'] ?? '') != 'active') throw AppException('Lượt thuê đã được trả trước đó');
      tx.update(stayRef, {
        'status': 'ended',
        'endAt': Timestamp.fromDate(endAt),
        'deduction': deduction,
        'refund': refund,
      });
      tx.update(roomRef, {'status': 'dirty', 'currentStayId': null});
      if (invoice != null) tx.set(invRef, invoice.toMap());
    });
  }

  // ---------- HÓA ĐƠN ----------
  Future<void> createMonthlyInvoice(Invoice inv) async {
    final ref = _col('invoices').doc('${inv.stayId}_${inv.month}');
    await _db.runTransaction((tx) async {
      final s = await tx.get(ref);
      if (s.exists) throw AppException('Phòng ${inv.roomName} đã có hóa đơn tháng ${inv.monthLabel}');
      tx.set(ref, inv.toMap());
    });
  }

  Future<void> markPaid(String id) => _col('invoices')
      .doc(id)
      .update({'status': 'paid', 'paidDate': Timestamp.fromDate(DateTime.now())});

  Future<Invoice?> lastMonthlyInvoice(String stayId, String roomId) async {
    final q = await _col('invoices').where('roomId', isEqualTo: roomId).get();
    final l = q.docs.map(Invoice.fromDoc).where((i) => !i.isStay).toList()
      ..sort((a, b) => b.month.compareTo(a.month));
    return l.isEmpty ? null : l.first;
  }

  // ---------- CHI PHÍ ----------
  Future<void> saveExpense(Expense e) async {
    if (e.id.isEmpty) {
      await _col('expenses').add(e.toMap());
    } else {
      await _col('expenses').doc(e.id).set(e.toMap());
    }
  }

  Future<void> deleteExpense(String id) => _col('expenses').doc(id).delete();

  // ---------- SỰ CỐ ----------
  Future<void> saveIssue(Issue i) async {
    if (i.id.isEmpty) {
      await _col('issues').add(i.toMap());
    } else {
      await _col('issues').doc(i.id).set(i.toMap());
    }
  }

  Future<void> deleteIssue(String id) => _col('issues').doc(id).delete();

  // ---------- CÀI ĐẶT ----------
  Future<void> savePrices(Map<String, Pricing> m) =>
      _prices.set({for (final e in m.entries) e.key: e.value.toMap()});

  Future<void> saveRates(Rates r) => _rates.set(r.toMap());
}
