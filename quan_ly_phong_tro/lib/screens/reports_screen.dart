import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/building_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/invoice_provider.dart';
import '../utils.dart';
import '../widgets.dart';
import 'building_screens.dart';

/// Báo cáo: doanh thu 12 tháng, lợi nhuận, thống kê thuế cho thuê nhà (toàn bộ các nhà).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String? sel; // tháng đang chọn (yyyyMM)

  static const int taxThreshold = 500000000; // ngưỡng doanh thu năm (tham khảo)

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final ip = context.watch<InvoiceProvider>();
    final ep = context.watch<ExpenseProvider>();
    final cs = Theme.of(context).colorScheme;

    final keys = lastMonths(12).reversed.toList(); // cũ → mới
    final cur = sel ?? keys.last;
    final mine = ip.invoices.where((i) => i.isPaid && bp.owns(i.buildingId)).toList();
    int rev(String k) => mine.where((i) => i.month == k).fold(0, (a, i) => a + i.total);
    int exp(String k) => ep.all.where((e) => bp.owns(e.buildingId) && e.month == k).fold(0, (a, e) => a + e.amount);
    final series = [for (final k in keys) rev(k)];
    final maxV = series.fold<int>(1, (a, b) => b > a ? b : a);

    final r = rev(cur), e = exp(cur), profit = r - e;

    // Thuế: tính theo NĂM DƯƠNG LỊCH, gộp tất cả các nhà (cùng một người nộp thuế).
    final year = DateTime.now().year;
    final yearRev = ip.invoices
        .where((i) => i.isPaid && i.month.startsWith('$year'))
        .fold<int>(0, (a, i) => a + i.total);
    final over = yearRev > taxThreshold;
    final gtgt = over ? (yearRev * 0.05).round() : 0;
    final tncn = over ? ((yearRev - taxThreshold) * 0.05).round() : 0;
    final progress = (yearRev / taxThreshold).clamp(0.0, 1.0);

    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 10, 12, 8),
        child: Row(children: [
          const Text('Báo cáo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(width: 10),
          const Flexible(child: BuildingChip()),
        ]),
      ),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Doanh thu 12 tháng gần nhất', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Chạm một cột để xem lợi nhuận tháng đó', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
          const SizedBox(height: 12),
          SizedBox(
            height: 130,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < keys.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => sel = keys[i]),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Container(
                        height: 4 + 90 * series[i] / maxV,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: keys[i] == cur ? dotColor('primary') : tone(context, 'green').bg,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(keys[i].substring(4), style: TextStyle(fontSize: 10, fontWeight: keys[i] == cur ? FontWeight.w800 : null)),
                    ]),
                  ),
                ),
            ]),
          ),
        ]),
      ),
      sectionTitle(context, 'Lợi nhuận tháng ${monthLabel(cur)}'),
      AppCard(
        child: Column(children: [
          kv('Doanh thu đã thu', money(r)),
          kv('Chi phí', '- ${money(e)}'),
          const Divider(),
          kv('Lợi nhuận', money(profit), bold: true, color: tone(context, profit >= 0 ? 'green' : 'red').fg),
        ]),
      ),
      sectionTitle(context, 'Thuế cho thuê nhà năm $year'),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Doanh thu năm (tất cả các nhà)', style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant))),
            statusChip(context, over ? 'Vượt ngưỡng' : 'Dưới ngưỡng', over ? 'orange' : 'green'),
          ]),
          const SizedBox(height: 2),
          Text(money(yearRev), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: tone(context, 'green').bg),
          ),
          const SizedBox(height: 4),
          Text('Ngưỡng ${money(taxThreshold)}/năm', style: const TextStyle(fontSize: 11.5)),
          const Divider(height: 22),
          if (!over)
            const Text('Doanh thu chưa vượt ngưỡng nên chưa phát sinh thuế GTGT và TNCN theo mức tham khảo.')
          else ...[
            kv('Thuế GTGT ước tính (5% doanh thu)', money(gtgt)),
            kv('Thuế TNCN ước tính (5% phần vượt ngưỡng)', money(tncn)),
            const Divider(),
            kv('Tổng ước tính', money(gtgt + tncn), bold: true),
          ],
        ]),
      ),
      noteBox(
        context,
        'orange',
        Icons.info_outline,
        const Text('Số liệu thuế chỉ là ước tính tham khảo từ doanh thu đã thu trong app. Quy định thuế hộ kinh doanh/cho thuê nhà '
            'thay đổi theo từng thời kỳ, hãy đối chiếu văn bản gốc hoặc hỏi cơ quan thuế/kế toán trước khi kê khai.'),
      ),
    ]);
  }
}
