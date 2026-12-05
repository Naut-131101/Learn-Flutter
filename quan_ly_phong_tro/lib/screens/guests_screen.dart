import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../nav.dart';
import '../providers/building_provider.dart';
import '../providers/room_provider.dart';
import '../providers/stay_provider.dart';
import '../services/billing.dart';
import '../services/docs.dart';
import '../utils.dart';
import '../widgets.dart';
import 'checkout_screen.dart';
import 'contract_screen.dart';
import 'guest_widgets.dart';
import 'invoice_form_screen.dart';
import 'issues_screen.dart';

/// Danh sách khách ĐANG thuê (trả phòng xong thì lượt thuê 'ended' nên tự biến mất).
class GuestsScreen extends StatefulWidget {
  const GuestsScreen({super.key});
  @override
  State<GuestsScreen> createState() => _GuestsScreenState();
}

class _GuestsScreenState extends State<GuestsScreen> {
  String q = '';

  bool _match(Stay s) {
    if (q.isEmpty) return true;
    final t = q.toLowerCase();
    if (s.roomName.toLowerCase().contains(t) || s.plates.toLowerCase().contains(t)) return true;
    return s.guests.any((g) =>
        g.name.toLowerCase().contains(t) || g.phone.contains(t) || g.idNumber.toLowerCase().contains(t));
  }

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final sp = context.watch<StayProvider>();
    final all = sp.active.where((s) => bp.owns(s.buildingId)).toList();
    final list = all.where(_match).toList();
    final total = all.fold<int>(0, (a, s) => a + s.guests.length);
    return Scaffold(
      appBar: appBarOf(context, 'Khách đang thuê'),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('$total khách • ${all.length} phòng • ${bp.currentName}', style: const TextStyle(fontSize: 12.5)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
          child: TextField(
            onChanged: (v) => setState(() => q = v.trim()),
            decoration: deco('Tìm theo tên, SĐT, CCCD, phòng, biển số').copyWith(prefixIcon: const Icon(Icons.search)),
          ),
        ),
        Expanded(
          child: !sp.loaded
              ? const Center(child: CircularProgressIndicator())
              : list.isEmpty
                  ? emptyState(context, Icons.people_outline, all.isEmpty ? 'Chưa có khách đang thuê' : 'Không tìm thấy')
                  : ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                      for (final s in list) _card(context, s),
                    ]),
        ),
      ]),
    );
  }

  Widget _card(BuildContext c, Stay s) {
    final d = Billing.contractDaysLeft(s);
    return AppCard(
      onTap: () => pushPage(c, StayDetailScreen(stayId: s.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          stackedAvatars(c, s.guests.map((g) => g.name).toList(), size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.repName, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${s.guests.length} khách • Phòng ${s.roomName}', style: const TextStyle(fontSize: 12.5)),
            ]),
          ),
          const Icon(Icons.chevron_right),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 4, children: [
          statusChip(c, rentalLabel(s.rentalType), rentalTone(s.rentalType)),
          if (d != null)
            statusChip(c, d < 0 ? 'HĐ đã hết hạn' : 'HĐ còn $d ngày', d <= 7 ? 'red' : d <= 30 ? 'orange' : 'grey'),
          if (s.undeclared > 0) statusChip(c, '${s.undeclared} chưa khai báo', 'orange'),
          if (s.plates.isNotEmpty) statusChip(c, 'Xe ${s.plates}', 'grey'),
        ]),
      ]),
    );
  }
}

// ======================= CHI TIẾT PHÒNG ĐANG THUÊ =======================
class StayDetailScreen extends StatelessWidget {
  final String stayId;
  const StayDetailScreen({super.key, required this.stayId});

  Future<void> _addGuest(BuildContext c, Stay s) async {
    if (s.guests.length >= s.capacity) {
      showMsg(c, 'Phòng đã đủ ${s.capacity} khách (tối đa)');
      return;
    }
    final g = await showGuestSheet(c);
    if (g == null || !c.mounted) return;
    await run(c, () => c.read<StayProvider>().addGuest(s.id, g), success: 'Đã thêm khách');
  }

  Future<void> _editInfo(BuildContext c, Stay s) async {
    final r = await showDialog<Map<String, dynamic>>(context: c, builder: (_) => _EditInfoDialog(stay: s));
    if (r == null || !c.mounted) return;
    await run(
      c,
      () => c.read<StayProvider>().updateInfo(s.id,
          plates: r['plates'] as String,
          deposit: r['deposit'] as int,
          contractEnd: r['end'] as DateTime?,
          handover: r['handover'] as String),
      success: 'Đã cập nhật',
    );
  }

  Future<void> _copyList(BuildContext c, Stay s) async {
    await Clipboard.setData(ClipboardData(text: Docs.lodgingList([s])));
    if (c.mounted) showMsg(c, 'Đã sao chép danh sách khách phòng ${s.roomName}');
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StayProvider>();
    final rp = context.watch<RoomProvider>();
    final s = sp.byId(stayId);
    if (s == null) {
      return Scaffold(
        appBar: appBarOf(context, 'Chi tiết'),
        body: emptyState(context, Icons.logout, 'Lượt thuê này đã kết thúc (khách đã trả phòng).'),
      );
    }
    final room = rp.byId(s.roomId);
    final d = Billing.contractDaysLeft(s);
    final undeclared = s.undeclared;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: appBarOf(context, 'Phòng ${s.roomName}', actions: [
        IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'Sửa thông tin thuê', onPressed: () => _editInfo(context, s)),
      ]),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        // ----- Thẻ trạng thái + giá + cọc + hợp đồng + xe -----
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              statusChip(context, rentalLabel(s.rentalType), rentalTone(s.rentalType)),
              const SizedBox(width: 8),
              Text(bedTypeOf(room?.bedType ?? 'double').label, style: const TextStyle(fontSize: 12.5)),
            ]),
            const SizedBox(height: 8),
            kv('Nhận phòng', fmtDateTime.format(s.startAt)),
            if (s.rentalType == 'monthly') kv('Giá tháng', money(s.price.month)),
            if (s.rentalType == 'daily') kv('Giá ngày', money(s.price.day)),
            if (s.rentalType == 'hourly')
              kv('Giá giờ', '${money(s.price.hourFirst)} / ${s.price.hourFirstCount}h đầu, +${money(s.price.hourNext)}/h'),
            kv('Tiền cọc', money(s.deposit)),
            if (s.contractEnd != null)
              kv('Hợp đồng đến',
                  '${fmtDate.format(s.contractEnd!)}${d == null ? '' : d < 0 ? ' (đã hết hạn)' : ' (còn $d ngày)'}',
                  color: d != null && d <= 30 ? tone(context, d <= 7 ? 'red' : 'orange').fg : null),
            kv('Biển số xe', s.plates.isEmpty ? '—' : s.plates),
            if (s.rentalType == 'monthly') kv('Điện / nước đầu kỳ', '${s.startElec} kWh / ${s.startWater} m³'),
          ]),
        ),

        // ----- Sổ lưu trú -----
        sectionTitle(context, 'Sổ lưu trú (${s.guests.length}/${s.capacity})',
            trailing: TextButton.icon(
                onPressed: () => _addGuest(context, s), icon: const Icon(Icons.person_add_alt), label: const Text('Thêm'))),
        for (final g in s.guests)
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              guestTile(
                context,
                g,
                trailing: PopupMenuButton<String>(
                  onSelected: (v) async {
                    final p = context.read<StayProvider>();
                    if (v == 'edit') {
                      final n = await showGuestSheet(context, initial: g);
                      if (n != null && context.mounted) await run(context, () => p.updateGuest(s.id, n), success: 'Đã cập nhật');
                    } else if (v == 'rep') {
                      await run(context, () => p.setRep(s.id, g.id), success: 'Đã đổi người đại diện');
                    } else if (v == 'del') {
                      if (await confirm(context, 'Xóa ${g.name} khỏi phòng?', ok: 'Xóa') && context.mounted) {
                        await run(context, () => p.removeGuest(s.id, g.id), success: 'Đã xóa khách');
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Sửa thông tin')),
                    if (!g.isRep) const PopupMenuItem(value: 'rep', child: Text('Đặt làm đại diện')),
                    if (s.guests.length > 1) const PopupMenuItem(value: 'del', child: Text('Xóa khỏi phòng')),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => run(context, () => context.read<StayProvider>().setDeclared(s.id, g.id, !g.declared)),
                  child: statusChip(context, g.declared ? '✓ Đã khai báo lưu trú' : 'Chưa khai báo • chạm để đánh dấu',
                      g.declared ? 'green' : 'orange'),
                ),
              ),
            ]),
          ),

        // ----- Khung nhắc 23:00 -----
        if (undeclared > 0)
          noteBox(
            context,
            'orange',
            Icons.alarm,
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$undeclared khách chưa khai báo lưu trú', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              const SizedBox(height: 2),
              const Text('Cần thông báo lưu trú với công an xã/phường trước 23:00 cùng ngày khách đến (qua VNeID hoặc Cổng dịch vụ công).'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                  onPressed: () => _copyList(context, s),
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Sao chép danh sách'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
                  onPressed: () => run(context, () => context.read<StayProvider>().setDeclared(s.id, null, true),
                      success: 'Đã đánh dấu tất cả đã khai báo'),
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Đánh dấu đã khai'),
                ),
              ]),
            ]),
          ),

        // ----- Bàn giao -----
        if (s.handover.trim().isNotEmpty)
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Tài sản bàn giao', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              const SizedBox(height: 4),
              Text(s.handover),
            ]),
          ),

        // ----- Hành động -----
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (s.rentalType == 'monthly')
              FilledButton.icon(
                onPressed: () => pushPage(context, InvoiceFormScreen(stay: s)),
                icon: const Icon(Icons.receipt_long),
                label: const Text('Lập hóa đơn tháng'),
              ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => pushPage(context, ContractScreen(stay: s)),
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Hợp đồng'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: room == null ? null : () => pushPage(context, IssueFormScreen(room: room)),
                  icon: const Icon(Icons.build_outlined),
                  label: const Text('Báo sự cố'),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: tone(context, 'red').fg),
              onPressed: () => pushPage(context, CheckOutScreen(stay: s)),
              icon: const Icon(Icons.logout),
              label: const Text('Trả phòng'),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _EditInfoDialog extends StatefulWidget {
  final Stay stay;
  const _EditInfoDialog({required this.stay});
  @override
  State<_EditInfoDialog> createState() => _EditInfoDialogState();
}

class _EditInfoDialogState extends State<_EditInfoDialog> {
  late final _plates = TextEditingController(text: widget.stay.plates);
  late final _deposit = TextEditingController(text: widget.stay.deposit.toString());
  late final _handover = TextEditingController(text: widget.stay.handover);
  late DateTime? _end = widget.stay.contractEnd;

  @override
  void dispose() {
    _plates.dispose();
    _deposit.dispose();
    _handover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sửa thông tin thuê'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: _plates, textCapitalization: TextCapitalization.characters, decoration: deco('Biển số xe')),
          const SizedBox(height: 10),
          TextField(controller: _deposit, keyboardType: TextInputType.number, decoration: deco('Tiền cọc (đ)')),
          const SizedBox(height: 10),
          TextField(controller: _handover, maxLines: 3, decoration: deco('Tài sản / tình trạng bàn giao')),
          if (widget.stay.rentalType == 'monthly') ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text(_end == null ? 'Chọn ngày hết hợp đồng' : 'Hết HĐ: ${fmtDate.format(_end!)}'),
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _end ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (d != null) setState(() => _end = d);
              },
            ),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 44)),
          onPressed: () {
            final dep = int.tryParse(_deposit.text.trim()) ?? 0;
            Navigator.pop(context, {
              'plates': _plates.text.trim(),
              'deposit': dep < 0 ? 0 : dep,
              'end': _end,
              'handover': _handover.text.trim(),
            });
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
