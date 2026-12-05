import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models.dart';
import '../services/firestore_service.dart';

class IssueProvider extends ChangeNotifier {
  final FirestoreService svc;
  List<Issue> all = [];
  late final StreamSubscription _s;

  IssueProvider(this.svc) {
    _s = svc.issuesStream().listen((l) {
      all = l;
      notifyListeners();
    }, onError: (_) {});
  }

  Future<void> save(Issue i) => svc.saveIssue(i);
  Future<void> delete(String id) => svc.deleteIssue(id);

  @override
  void dispose() {
    _s.cancel();
    super.dispose();
  }
}
