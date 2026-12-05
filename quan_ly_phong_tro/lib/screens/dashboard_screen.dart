import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../nav.dart';
import '../providers/auth_provider.dart';
import '../providers/building_provider.dart';
import '../providers/invoice_provider.dart';
import '../providers/issue_provider.dart';
import '../providers/room_provider.dart';
import '../providers/stay_provider.dart';
import '../services/billing.dart';
import '../utils.dart';
import '../widgets.dart';
import 'building_screens.dart';
import 'guests_screen.dart';
import 'home_screen.dart';
import 'issues_screen.dart';
import 'lodging_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final rp = context.watch<RoomProvider>();
    final sp = context.watch<StayProvider>();
    final ip = context.watch<InvoiceProvider>();
    final isp = context.watch<IssueProvider>();
    final user = context.read<AuthProvider>().user;

    final rooms = rp.rooms.where((r) => bp.owns(r.buildingId)).toList();
    final stays = sp.active.where((s) => bp.owns(s.buildingId)).toList();
    final invs = ip.invoices.where((i) => bp.owns(i.buildingId)).toList();
    final issues = isp.all.where((i) => bp.owns(i.buildingId) && !i.isDone).toList();

    final now = DateTime.now();
    int rev(String key) => invs.where((i) => i.isPaid && i.month == key).fold(0, (a, i) => a + i.total);
    final keys = lastMonths(6).reversed.toList();
    final series = [for (final k in keys) rev(k)];
    final cur = series.last;
    final prev = series[series.length - 2];
    final maxV = series.fold<int>(1, (a, b) => b > a ? b : a);

    final total = rooms.length;
    final occ = rooms.where((r) => r.isOccupied).length;
    final dirty = rooms.where((r) => r.isDirty).length;
    final pct = total == 0 ? 0.0 : occ / total;
    final unpaid = invs.where((i) => !i.isPaid).fold<int>(0, (a, i) => a + i.total);
    final overdue = invs.where((i) => i.isOverdue).toList();
    final expiring = stays.where((s) {
      final d = Billing.contractDaysLeft(s);
      return d != null && d <= 30;
    }).toList();
    final undeclared = stays.fold<int>(0, (a, s) => a + s.undeclared);
    final visaSoon = <String>[];
    for (final s in stays) {
      for (final g in s.guests) {
        if (g.foreign && g.visaExpiry != null && g.visaExpiry!.difference(now).inDays <= 14) {
          visaSoon.add('${g.name} (P${s.roomName})');
        }
      }
    }

    final todos = <Widget>[
      if (undeclared > 0)
        _todo(context, Icons.edit_note, 'orange', '$undeclared khách chưa khai báo lưu trú',
            'Thông báo lưu trú trước 23:00 (VNeID / Cổng DVC)', () => pushPage(context, const LodgingScreen())),
      if (visaSoon.isNotEmpty)
        _todo(context, Icons.flight_land, 'red', 'Visa sắp hết hạn', visaSoon.join(', '),
            () => pushPage(context, const LodgingScreen())),
      if (overdue.isNotEmpty)
        _todo(context, Icons.receipt_long, 'red', '${overdue.length} hóa đơn quá hạn',
            money(overdue.fold<int>(0, (a, i) => a + i.total)), () => homeTab.value = 2),
      for (final s in expiring.take(3))
        _todo(
          context,
          Icons.description_outlined,
          'blue',
          'Phòng ${s.roomName}: ${Billing.contractDaysLeft(s)! < 0 ? 'HĐ đã hết hạn' : 'HĐ còn ${Billing.contractDaysLeft(s)} ngày'}',
          'Gia hạn hoặc thanh lý hợp đồng',
          () => pushPage(context, StayDetailScreen(stayId: s.id)),
        ),
      if (issues.isNotEmpty)
        _todo(context, Icons.build_outlined, 'orange', '${issues.length} sự cố chưa xong', 'Xem và cập nhật tiến độ',
            () => pushPage(context, const IssuesScreen())),
    ];

    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 10, 16, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${weekdayVi(now)}, ${fmtDate.format(now)}',
              style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          Text('Chào ${firstName(user?.displayName)} 👋', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Align(alignment: Alignment.centerLeft, child: BuildingChip()),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              flex: 7,
              child: AppCard(
                margin: const EdgeInsets.all(4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Doanh thu tháng ${now.month}', style: const TextStyle(fontSize: 12.5)),
                  const SizedBox(height: 2),
                  Text(moneyShort(cur), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  if (prev > 0)
                    Text(
                      '${cur >= prev ? '▲' : '▼'} ${((cur - prev).abs() * 100 / prev).round()}% so với tháng trước',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: tone(context, cur >= prev ? 'green' : 'red').fg),
                    )
                  else
                    const Text('Chưa có tháng trước để so sánh', style: TextStyle(fontSize: 11.5)),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 34,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      for (var i = 0; i < series.length; i++)
                        Expanded(
                          child: Container(
                            height: 4 + 30 * series[i] / maxV,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i == series.length - 1 ? dotColor('primary') : tone(context, 'green').bg,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
            Expanded(
              flex: 4,
              child: AppCard(
                margin: const EdgeInsets.all(4),
                padding: const EdgeInsets.all(10),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('Lấp đầy', style: TextStyle(fontSize: 12.5)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(alignment: Alignment.center, children: [
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: CircularProgressIndicator(value: pct, strokeWidth: 7, backgroundColor: tone(context, 'green').bg),
                      ),
                      Text('${(pct * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Text('$occ/$total phòng', style: const TextStyle(fontSize: 12)),
                ]),
              ),
            ),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(children: [
          statTile(context, moneyShort(unpaid), 'Công nợ', toneKey: unpaid > 0 ? 'red' : null, onTap: () => homeTab.value = 2),
          statTile(context, '${expiring.length}', 'HĐ sắp hết', toneKey: expiring.isNotEmpty ? 'orange' : null),
          statTile(context, '$dirty', 'Chưa dọn', toneKey: dirty > 0 ? 'orange' : null, onTap: () => homeTab.value = 1),
        ]),
      ),
      sectionTitle(context, 'Cần xử lý hôm nay'),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: todos.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Center(child: Text('Không có việc cần xử lý 🎉')),
              )
            : Column(children: [
                for (var i = 0; i < todos.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                  todos[i],
                ],
              ]),
      ),
      sectionTitle(context, 'Phòng', trailing: TextButton(onPressed: () => homeTab.value = 1, child: const Text('Xem tất cả'))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in rooms.take(9))
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => homeTab.value = 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: cardColor(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dotColor(r.isFree ? 'green' : r.isOccupied ? 'primary' : 'orange'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          if (rooms.isEmpty) const Text('Chưa có phòng. Vào tab Phòng để thêm.'),
        ]),
      ),
    ]);
  }

  Widget _todo(BuildContext c, IconData ic, String tk, String title, String sub, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          iconBox(c, ic, tk, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            ]),
          ),
          const Icon(Icons.chevron_right),
        ]),
      ),
    );
  }
}
