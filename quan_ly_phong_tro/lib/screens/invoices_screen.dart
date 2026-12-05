import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../nav.dart';
import '../providers/building_provider.dart';
import '../providers/invoice_provider.dart';
import '../providers/stay_provider.dart';
import '../utils.dart';
import '../widgets.dart';
import 'building_screens.dart';
import 'invoice_detail_screen.dart';
import 'invoice_form_screen.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});
  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  String filter = 'all';

  bool _ok(Invoice i) {
    switch (filter) {
      case 'unpaid':
        return !i.isPaid;
      case 'overdue':
        return i.isOverdue;
      case 'paid':
        return i.isPaid;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final ip = context.watch<InvoiceProvider>();
    final all = ip.invoices.where((i) => bp.owns(i.buildingId)).toList();
    final list = all.where(_ok).toList();
    final unpaid = all.where((i) => !i.isPaid).toList();
    final unpaidTotal = unpaid.fold<int>(0, (a, i) => a + i.total);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final has = context.read<StayProvider>().active.any((s) => s.rentalType == 'monthly' && bp.owns(s.buildingId));
          if (!has) {
            showMsg(context, 'Chưa có phòng nào đang thuê theo tháng');
            return;
          }
          pushPage(context, const InvoiceFormScreen());
        },
        icon: const Icon(Icons.add),
        label: const Text('Lập hóa đơn'),
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 10, 12, 2),
          child: Row(children: [
            const Text('Hóa đơn', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            const Flexible(child: BuildingChip()),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
          child: Text(unpaid.isEmpty ? 'Không có hóa đơn nợ' : '${unpaid.length} chưa thu • ${money(unpaidTotal)}',
              style: const TextStyle(fontSize: 12.5)),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            for (final f in const [
              ['all', 'Tất cả'],
              ['unpaid', 'Chưa thu'],
              ['overdue', 'Quá hạn'],
              ['paid', 'Đã thu'],
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(f[1]), selected: filter == f[0], onSelected: (_) => setState(() => filter = f[0])),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        if (!ip.loaded)
          const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
        else if (list.isEmpty)
          SizedBox(height: 260, child: emptyState(context, Icons.receipt_long_outlined, 'Chưa có hóa đơn'))
        else
          for (final i in list) _card(context, i),
      ]),
    );
  }

  Widget _card(BuildContext c, Invoice i) {
    final key = i.isPaid ? 'green' : i.isOverdue ? 'red' : 'orange';
    final label = i.isPaid ? 'Đã thu' : i.isOverdue ? 'Quá hạn' : 'Chưa thu';
    return AppCard(
      onTap: () => pushPage(c, InvoiceDetailScreen(invoiceId: i.id)),
      child: Column(children: [
        Row(children: [
          iconBox(c, rentalIcon(i.rentalType), rentalTone(i.rentalType)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Phòng ${i.roomName} • ${i.isStay ? rentalLabel(i.rentalType) : i.monthLabel}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(i.repName, style: const TextStyle(fontSize: 12.5)),
              Text(i.isPaid ? 'Thu ${fmtDate.format(i.paidDate ?? i.dueDate)}' : 'Hạn ${fmtDate.format(i.dueDate)}',
                  style: const TextStyle(fontSize: 12)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money(i.total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 4),
            statusChip(c, label, key),
          ]),
        ]),
        if (!i.isPaid) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () async {
                if (await confirm(c, 'Xác nhận đã thu ${money(i.total)} của phòng ${i.roomName}?') && c.mounted) {
                  await run(c, () => c.read<InvoiceProvider>().markPaid(i.id), success: 'Đã ghi nhận thanh toán');
                }
              },
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('Đã thu tiền'),
            ),
          ),
        ],
      ]),
    );
  }
}
