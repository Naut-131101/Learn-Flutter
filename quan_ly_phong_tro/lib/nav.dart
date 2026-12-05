import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/building_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/invoice_provider.dart';
import 'providers/issue_provider.dart';
import 'providers/room_provider.dart';
import 'providers/stay_provider.dart';

/// Route được push nằm NGOÀI cây provider của màn hình hiện tại,
/// nên phải truyền lại các provider cho trang mới.
Future<T?> pushPage<T>(BuildContext context, Widget page) {
  final bp = context.read<BuildingProvider>();
  final rp = context.read<RoomProvider>();
  final sp = context.read<StayProvider>();
  final ip = context.read<InvoiceProvider>();
  final ep = context.read<ExpenseProvider>();
  final isp = context.read<IssueProvider>();
  return Navigator.of(context).push<T>(MaterialPageRoute(
    builder: (_) => MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: bp),
        ChangeNotifierProvider.value(value: rp),
        ChangeNotifierProvider.value(value: sp),
        ChangeNotifierProvider.value(value: ip),
        ChangeNotifierProvider.value(value: ep),
        ChangeNotifierProvider.value(value: isp),
      ],
      child: page,
    ),
  ));
}
