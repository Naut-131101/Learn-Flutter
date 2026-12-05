import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../nav.dart';
import '../providers/auth_provider.dart';
import '../providers/building_provider.dart';
import '../providers/invoice_provider.dart';
import '../providers/issue_provider.dart';
import '../providers/stay_provider.dart';
import '../providers/theme_provider.dart';
import '../utils.dart';
import '../widgets.dart';
import 'building_screens.dart';
import 'expenses_screen.dart';
import 'guests_screen.dart';
import 'issues_screen.dart';
import 'lodging_screen.dart';
import 'settings_screens.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  Widget _item(BuildContext c, IconData ic, String tk, String title, String sub, VoidCallback onTap, {Widget? badge}) {
    return AppCard(
      onTap: onTap,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(children: [
        iconBox(c, ic, tk, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(sub, style: const TextStyle(fontSize: 12.5)),
          ]),
        ),
        if (badge != null) badge,
        const Icon(Icons.chevron_right),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = context.watch<AuthProvider>().user;
    final theme = context.watch<ThemeProvider>();
    final bp = context.watch<BuildingProvider>();
    final sp = context.watch<StayProvider>();
    final isp = context.watch<IssueProvider>();
    final ip = context.watch<InvoiceProvider>();
    final stays = sp.active.where((s) => bp.owns(s.buildingId)).toList();
    final undeclared = stays.fold<int>(0, (a, s) => a + s.undeclared);
    final openIssues = isp.all.where((i) => bp.owns(i.buildingId) && !i.isDone).length;

    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 10, 12, 8),
        child: const Text('Thêm', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      ),
      AppCard(
        child: Row(children: [
          avatar(context, u?.displayName ?? u?.email ?? '?', size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u?.displayName ?? 'Chủ trọ', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(u?.email ?? '', style: const TextStyle(fontSize: 12.5)),
            ]),
          ),
        ]),
      ),
      sectionTitle(context, 'Quản lý'),
      _item(context, Icons.people_outline, 'blue', 'Khách đang thuê', '${stays.fold<int>(0, (a, s) => a + s.guests.length)} khách',
          () => pushPage(context, const GuestsScreen())),
      _item(context, Icons.fact_check_outlined, 'orange', 'Sổ lưu trú', 'Khai báo lưu trú, visa khách nước ngoài',
          () => pushPage(context, const LodgingScreen()),
          badge: undeclared > 0 ? statusChip(context, '$undeclared chưa khai', 'orange') : null),
      _item(context, Icons.payments_outlined, 'green', 'Chi phí', 'Sửa chữa, vệ sinh, chi phí chung...',
          () => pushPage(context, const ExpensesScreen())),
      _item(context, Icons.build_outlined, 'red', 'Sự cố & bảo trì', 'Báo hỏng và theo dõi sửa chữa',
          () => pushPage(context, const IssuesScreen()),
          badge: openIssues > 0 ? statusChip(context, '$openIssues đang mở', 'red') : null),
      _item(context, Icons.home_work_outlined, 'grey', 'Nhà / khu', '${bp.buildings.length} nhà • đang chọn: ${bp.currentName}',
          () => pushPage(context, const BuildingsScreen())),
      sectionTitle(context, 'Cài đặt'),
      _item(context, Icons.bed_outlined, 'blue', 'Bảng giá loại phòng', 'Giá tháng, ngày, giờ theo loại giường',
          () => pushPage(context, const PricesScreen())),
      _item(context, Icons.bolt, 'orange', 'Điện nước & thanh toán',
          'Điện ${money(ip.rates.elec)} • Nước ${money(ip.rates.water)} • ${ip.rates.hasBank ? bankName(ip.rates.bankBin) : 'chưa cài ngân hàng'}',
          () => pushPage(context, const RatesScreen())),
      AppCard(
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: SwitchListTile(
          secondary: const Icon(Icons.dark_mode_outlined),
          title: const Text('Chế độ tối'),
          value: theme.isDark,
          onChanged: (v) => context.read<ThemeProvider>().setDark(v),
        ),
      ),
      AppCard(
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: ListTile(
          leading: const Icon(Icons.logout, color: Color(0xFFD93025)),
          title: const Text('Đăng xuất'),
          onTap: () async {
            if (await confirm(context, 'Đăng xuất khỏi tài khoản?', ok: 'Đăng xuất') && context.mounted) {
              await context.read<AuthProvider>().signOut();
            }
          },
        ),
      ),
    ]);
  }
}
