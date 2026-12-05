import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../nav.dart';
import '../providers/building_provider.dart';
import '../providers/stay_provider.dart';
import '../services/docs.dart';
import '../utils.dart';
import '../widgets.dart';
import 'guest_widgets.dart';
import 'guests_screen.dart';

/// Sổ lưu trú: tất cả khách đang ở, trạng thái khai báo, cảnh báo visa.
class LodgingScreen extends StatefulWidget {
  const LodgingScreen({super.key});
  @override
  State<LodgingScreen> createState() => _LodgingScreenState();
}

class _LodgingScreenState extends State<LodgingScreen> {
  bool onlyUndeclared = false;

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final sp = context.watch<StayProvider>();
    final stays = sp.active.where((s) => bp.owns(s.buildingId)).toList()..sort((a, b) => a.roomName.compareTo(b.roomName));
    final rows = <MapEntry<Stay, Guest>>[
      for (final s in stays)
        for (final g in s.guests)
          if (!onlyUndeclared || !g.declared) MapEntry(s, g),
    ];
    final undeclared = stays.fold<int>(0, (a, s) => a + s.undeclared);
    final now = DateTime.now();

    return Scaffold(
      appBar: appBarOf(context, 'Sổ lưu trú'),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        noteBox(
          context,
          'blue',
          Icons.gavel,
          const Text('Chủ nhà trọ phải thông báo lưu trú cho công an xã/phường trước 23:00 cùng ngày khách đến '
              '(VNeID hoặc Cổng dịch vụ công). Khách nước ngoài khai báo qua khách sạn/cơ sở lưu trú theo quy định. '
              'Nội dung chỉ để tham khảo, hãy đối chiếu văn bản pháp luật hiện hành.'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(children: [
            Expanded(
              child: Wrap(spacing: 8, children: [
                ChoiceChip(label: Text('Tất cả (${stays.fold<int>(0, (a, s) => a + s.guests.length)})'), selected: !onlyUndeclared, onSelected: (_) => setState(() => onlyUndeclared = false)),
                ChoiceChip(label: Text('Chưa khai ($undeclared)'), selected: onlyUndeclared, onSelected: (_) => setState(() => onlyUndeclared = true)),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: Docs.lodgingList(stays)));
                  if (context.mounted) showMsg(context, 'Đã sao chép danh sách khách chưa khai báo');
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Sao chép chưa khai'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: undeclared == 0
                    ? null
                    : () async {
                        if (!await confirm(context, 'Đánh dấu TẤT CẢ khách là đã khai báo?', ok: 'Đánh dấu')) return;
                        if (!context.mounted) return;
                        final p = context.read<StayProvider>();
                        await run(context, () async {
                          for (final s in stays.where((s) => s.undeclared > 0)) {
                            await p.setDeclared(s.id, null, true);
                          }
                        }, success: 'Đã đánh dấu');
                      },
                icon: const Icon(Icons.done_all, size: 18),
                label: const Text('Đã khai hết'),
              ),
            ),
          ]),
        ),
        if (rows.isEmpty)
          SizedBox(height: 220, child: emptyState(context, Icons.fact_check_outlined, 'Không có khách nào ở bộ lọc này')),
        for (final e in rows)
          AppCard(
            onTap: () => pushPage(context, StayDetailScreen(stayId: e.key.id)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              avatar(context, e.value.name, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.value.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('Phòng ${e.key.roomName} • đến ${fmtDate.format(e.key.startAt)}', style: const TextStyle(fontSize: 12.5)),
                  Text('${e.value.idLabel}: ${e.value.idNumber}', style: const TextStyle(fontSize: 12.5)),
                  if (e.value.foreign && e.value.visaExpiry != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: statusChip(
                        context,
                        e.value.visaExpiry!.isBefore(now)
                            ? 'Visa đã hết hạn ${fmtDate.format(e.value.visaExpiry!)}'
                            : 'Visa đến ${fmtDate.format(e.value.visaExpiry!)}',
                        e.value.visaExpiry!.difference(now).inDays <= 14 ? 'red' : 'blue',
                      ),
                    ),
                ]),
              ),
              InkWell(
                onTap: () => run(context, () => context.read<StayProvider>().setDeclared(e.key.id, e.value.id, !e.value.declared)),
                child: statusChip(context, e.value.declared ? 'Đã khai' : 'Chưa khai', e.value.declared ? 'green' : 'orange'),
              ),
            ]),
          ),
      ]),
    );
  }
}
