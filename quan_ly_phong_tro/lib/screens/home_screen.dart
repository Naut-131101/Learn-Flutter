import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'invoices_screen.dart';
import 'more_screen.dart';
import 'reports_screen.dart';
import 'rooms_screen.dart';

/// Tab đang chọn; các màn hình khác có thể đổi để chuyển tab (VD: từ Tổng quan sang Hóa đơn).
final ValueNotifier<int> homeTab = ValueNotifier<int>(0);

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: homeTab,
      builder: (context, i, _) => Scaffold(
        body: IndexedStack(index: i, children: const [
          DashboardScreen(),
          RoomsScreen(),
          InvoicesScreen(),
          ReportsScreen(),
          MoreScreen(),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (v) => homeTab.value = v,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Tổng quan'),
            NavigationDestination(icon: Icon(Icons.bed_outlined), selectedIcon: Icon(Icons.bed), label: 'Phòng'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Hóa đơn'),
            NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Báo cáo'),
            NavigationDestination(icon: Icon(Icons.menu), selectedIcon: Icon(Icons.menu_open), label: 'Thêm'),
          ],
        ),
      ),
    );
  }
}
