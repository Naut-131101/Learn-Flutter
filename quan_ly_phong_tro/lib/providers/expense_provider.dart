import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models.dart';
import '../services/firestore_service.dart';

class ExpenseProvider extends ChangeNotifier {
  final FirestoreService svc;
  List<Expense> all = [];
  late final StreamSubscription _s;

  ExpenseProvider(this.svc) {
    _s = svc.expensesStream().listen((l) {
      all = l;
      notifyListeners();
    }, onError: (_) {});
  }

  Future<void> save(Expense e) => svc.saveExpense(e);
  Future<void> delete(String id) => svc.deleteExpense(id);

  @override
  void dispose() {
    _s.cancel();
    super.dispose();
  }
}
