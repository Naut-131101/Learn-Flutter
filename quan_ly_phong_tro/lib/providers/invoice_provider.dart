import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models.dart';
import '../services/firestore_service.dart';

class InvoiceProvider extends ChangeNotifier {
  final FirestoreService svc;
  List<Invoice> invoices = [];
  Rates rates = const Rates();
  bool loaded = false;
  late final StreamSubscription _s1, _s2;

  InvoiceProvider(this.svc) {
    _s1 = svc.invoicesStream().listen((l) {
      invoices = l;
      loaded = true;
      notifyListeners();
    }, onError: (_) {
      loaded = true;
      notifyListeners();
    });
    _s2 = svc.ratesStream().listen((r) {
      rates = r;
      notifyListeners();
    });
  }

  int get unpaidCount => invoices.where((i) => !i.isPaid).length;
  int get overdueCount => invoices.where((i) => i.isOverdue).length;
  int get unpaidTotal => invoices.where((i) => !i.isPaid).fold(0, (a, i) => a + i.total);

  Future<Invoice?> lastMonthly(String stayId, String roomId) => svc.lastMonthlyInvoice(stayId, roomId);
  Future<void> createMonthly(Invoice i) => svc.createMonthlyInvoice(i);
  Future<void> markPaid(String id) => svc.markPaid(id);
  Future<void> saveRates(Rates r) => svc.saveRates(r);

  @override
  void dispose() {
    _s1.cancel();
    _s2.cancel();
    super.dispose();
  }
}
