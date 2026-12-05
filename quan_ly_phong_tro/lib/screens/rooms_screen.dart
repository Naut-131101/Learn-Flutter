import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../nav.dart';
import '../providers/building_provider.dart';
import '../providers/room_provider.dart';
import '../providers/stay_provider.dart';
import '../services/billing.dart';
import '../utils.dart';
import '../widgets.dart';
import 'building_screens.dart';
import 'checkin_screen.dart';
import 'guests_screen.dart';
import 'issues_screen.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});
  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  String filter = 'all';
  int? floor;
  bool grid = true;

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final rp = context.watch<RoomProvider>();
    final sp = context.watch<StayProvider>();
    final all = rp.rooms.where((r) => bp.owns(r.buildingId)).toList();
    final floors = (all.map((r) => r.floor).toSet().toList())..sort();
    final fl = floors.contains(floor) ? floor : null;
    final rooms = all
        .where((r) => (filter == 'all' || r.status == filter) && (fl == null || r.floor == fl))
        .toList();
    int cnt(String s) => s == 'all' ? all.length : all.where((r) => r.status == s).length;

    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => pushPage(context, const RoomFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Thêm phòng'),
      ),
      body: !rp.loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.only(bottom: 96), children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 10, 12, 8),
                child: Row(children: [
                  const Text('Phòng', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 10),
                  const Flexible(child: BuildingChip()),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      _toggle(Icons.grid_view_rounded, grid, () => setState(() => grid = true)),
                      _toggle(Icons.view_agenda_outlined, !grid, () => setState(() => grid = false)),
                    ]),
                  ),
                ]),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(children: [
                  for (final f in const [
                    ['all', 'Tất cả'],
                    ['empty', 'Trống'],
                    ['occupied', 'Đang thuê'],
                    ['dirty', 'Chưa dọn'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${f[1]} ${cnt(f[0])}'),
                        selected: filter == f[0],
                        onSelected: (_) => setState(() => filter = f[0]),
                      ),
                    ),
                ]),
              ),
              if (floors.length > 1)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                  child: Row(children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(label: const Text('Mọi tầng'), selected: fl == null, onSelected: (_) => setState(() => floor = null)),
                    ),
                    for (final f in floors)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(label: Text('Tầng $f'), selected: fl == f, onSelected: (_) => setState(() => floor = f)),
                      ),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                child: Text('Nhấn giữ một phòng để sửa, xóa hoặc báo sự cố',
                    style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
              ),
              if (all.isEmpty)
                SizedBox(height: 300, child: emptyState(context, Icons.bed_outlined, 'Chưa có phòng nào.\nBấm "Thêm phòng" để bắt đầu.'))
              else if (rooms.isEmpty)
                SizedBox(height: 200, child: emptyState(context, Icons.search_off, 'Không có phòng ở bộ lọc này'))
              else if (grid)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 156,
                  ),
                  itemCount: rooms.length,
                  itemBuilder: (_, i) => _tile(context, rp, sp, rooms[i]),
                )
              else
                for (final r in rooms) _row(context, rp, sp, r),
            ]),
    );
  }

  Widget _toggle(IconData ic, bool on, VoidCallback f) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: f,
      child: Container(
        width: 36,
        height: 32,
        decoration: BoxDecoration(color: on ? cardColor(context) : Colors.transparent, borderRadius: BorderRadius.circular(9)),
        child: Icon(ic, size: 18, color: on ? cs.primary : cs.onSurfaceVariant),
      ),
    );
  }

  void _open(BuildContext c, Room r, Stay? stay) {
    if (stay != null) {
      pushPage(c, StayDetailScreen(stayId: stay.id));
    } else if (r.isFree) {
      pushPage(c, CheckInScreen(room: r));
    } else {
      showMsg(c, 'Phòng chưa dọn. Bấm "Đã dọn xong" để cho thuê lại');
    }
  }

  Future<void> _menu(BuildContext c, Room r) async {
    final v = await showModalBottomSheet<String>(
      context: c,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Phòng ${r.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
          ),
          ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Sửa phòng'), onTap: () => Navigator.pop(c, 'edit')),
          ListTile(leading: const Icon(Icons.build_outlined), title: const Text('Báo sự cố / bảo trì'), onTap: () => Navigator.pop(c, 'issue')),
          ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Xóa phòng'), onTap: () => Navigator.pop(c, 'del')),
        ]),
      ),
    );
    if (v == null || !c.mounted) return;
    if (v == 'edit') {
      pushPage(c, RoomFormScreen(room: r));
    } else if (v == 'issue') {
      pushPage(c, IssueFormScreen(room: r));
    } else if (await confirm(c, 'Xóa phòng ${r.name}?', ok: 'Xóa') && c.mounted) {
      await run(c, () => c.read<RoomProvider>().delete(r.id), success: 'Đã xóa phòng');
    }
  }

  String _statusText(Room r, Stay? s) => s != null ? rentalLabel(s.rentalType) : r.isFree ? 'Trống' : 'Chưa dọn';
  String _statusTone(Room r, Stay? s) => s != null ? rentalTone(s.rentalType) : r.isFree ? 'green' : 'red';

  Widget _tile(BuildContext c, RoomProvider rp, StayProvider sp, Room r) {
    final stay = r.isOccupied ? sp.ofRoom(r.id) : null;
    final price = rp.priceOf(r);
    final bt = bedTypeOf(r.bedType);
    Color? bg;
    if (r.isFree) bg = tone(c, 'green').bg.withAlpha(90);
    if (r.isDirty) bg = tone(c, 'orange').bg.withAlpha(130);

    Widget bottom;
    if (stay != null) {
      final d = Billing.contractDaysLeft(stay);
      final txt = stay.rentalType == 'hourly'
          ? durationText(DateTime.now().difference(stay.startAt))
          : d == null
              ? rentalLabel(stay.rentalType)
              : d < 0
                  ? 'HĐ đã hết hạn'
                  : 'HĐ còn $d ngày';
      final warn = d != null && d <= 30;
      bottom = Text(txt,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: warn ? tone(c, d <= 7 ? 'red' : 'orange').fg : null));
    } else if (r.isFree) {
      bottom = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(money(price.month), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const Text('/tháng', style: TextStyle(fontSize: 11.5)),
      ]);
    } else {
      bottom = SizedBox(
        width: double.infinity,
        height: 34,
        child: FilledButton.tonal(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 34), padding: EdgeInsets.zero),
          onPressed: () => run(c, () => c.read<RoomProvider>().markClean(r.id), success: 'Phòng ${r.name} đã sẵn sàng'),
          child: const Text('Đã dọn xong', style: TextStyle(fontSize: 12.5)),
        ),
      );
    }

    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(12),
      color: bg,
      onTap: () => _open(c, r, stay),
      onLongPress: () => _menu(c, r),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(r.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800))),
          statusChip(c, _statusText(r, stay), _statusTone(r, stay)),
        ]),
        Text('${bt.label} • ${stay != null ? '${stay.guests.length}/${stay.capacity}' : 'tối đa ${bt.capacity}'} khách',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
        if (stay != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            stackedAvatars(c, stay.guests.map((g) => g.name).toList(), size: 24),
            if (stay.undeclared > 0) ...[
              const SizedBox(width: 8),
              Icon(Icons.edit_note, size: 18, color: tone(c, 'orange').fg),
            ],
          ]),
        ],
        const Spacer(),
        bottom,
      ]),
    );
  }

  Widget _row(BuildContext c, RoomProvider rp, StayProvider sp, Room r) {
    final stay = r.isOccupied ? sp.ofRoom(r.id) : null;
    final price = rp.priceOf(r);
    final bt = bedTypeOf(r.bedType);
    final d = stay == null ? null : Billing.contractDaysLeft(stay);
    final info = <String>[
      if (stay != null) ...[
        if (d != null) (d < 0 ? 'HĐ đã hết hạn' : 'HĐ còn $d ngày'),
        if (stay.plates.isNotEmpty) 'Xe ${stay.plates}',
        if (stay.undeclared > 0) '${stay.undeclared} khách chưa khai báo',
      ],
    ];
    return AppCard(
      onTap: () => _open(c, r, stay),
      onLongPress: () => _menu(c, r),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          iconBox(c, Icons.bed_outlined, 'grey'),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text(
                stay != null ? '${bt.label} • ${stay.repName}${stay.guests.length > 1 ? ' +${stay.guests.length - 1}' : ''}' : bt.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5),
              ),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            statusChip(c, _statusText(r, stay), _statusTone(r, stay)),
            if (r.isFree) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${money(price.month)}/th', style: const TextStyle(fontSize: 12))),
          ]),
          IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.more_vert), onPressed: () => _menu(c, r)),
        ]),
        if (info.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(info.join('  •  '), style: const TextStyle(fontSize: 12.5)),
        ],
        if (r.isDirty) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => run(c, () => c.read<RoomProvider>().markClean(r.id), success: 'Phòng ${r.name} đã sẵn sàng'),
              icon: const Icon(Icons.cleaning_services, size: 18),
              label: const Text('Đã dọn xong'),
            ),
          ),
        ],
      ]),
    );
  }
}

// ======================= FORM THÊM / SỬA PHÒNG =======================
class RoomFormScreen extends StatefulWidget {
  final Room? room;
  const RoomFormScreen({super.key, this.room});
  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.room?.name);
  late final _floor = TextEditingController(text: (widget.room?.floor ?? 1).toString());
  late final _m = TextEditingController(text: widget.room?.ovMonth?.toString() ?? '');
  late final _d = TextEditingController(text: widget.room?.ovDay?.toString() ?? '');
  late final _h1 = TextEditingController(text: widget.room?.ovHourFirst?.toString() ?? '');
  late final _hn = TextEditingController(text: widget.room?.ovHourNext?.toString() ?? '');
  late String _bed = widget.room?.bedType ?? 'double';
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _floor, _m, _d, _h1, _hn]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _opt(TextEditingController c) => int.tryParse(c.text.trim());

  String? _optValidator(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final n = int.tryParse(t);
    return n == null || n < 0 ? 'Nhập số ≥ 0 hoặc để trống' : null;
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _saving = true);
    final old = widget.room;
    final bid = old?.buildingId.isNotEmpty == true ? old!.buildingId : context.read<BuildingProvider>().currentId;
    final r = Room(
      id: old?.id ?? '',
      name: _name.text.trim(),
      bedType: _bed,
      buildingId: bid,
      floor: int.tryParse(_floor.text.trim()) ?? 1,
      status: old?.status ?? 'empty',
      currentStayId: old?.currentStayId,
      ovMonth: _opt(_m),
      ovDay: _opt(_d),
      ovHourFirst: _opt(_h1),
      ovHourNext: _opt(_hn),
    );
    try {
      await context.read<RoomProvider>().save(r);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showMsg(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rp = context.watch<RoomProvider>();
    final base = rp.prices[_bed] ?? defaultPricing[_bed]!;
    final locked = widget.room?.isOccupied ?? false;
    return Scaffold(
      appBar: appBarOf(context, widget.room == null ? 'Thêm phòng' : 'Sửa phòng'),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _name,
            decoration: deco('Tên / số phòng', hint: 'VD: P101'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Nhập tên phòng' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _floor,
            keyboardType: TextInputType.number,
            decoration: deco('Tầng'),
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              return n == null || n < 0 || n > 99 ? 'Nhập tầng (0–99)' : null;
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _bed,
            isExpanded: true,
            decoration: deco(locked ? 'Loại phòng (đang có khách, không đổi được)' : 'Loại phòng (theo giường)'),
            items: [
              for (final b in bedTypes)
                DropdownMenuItem(value: b.key, child: Text('${b.label} • ${b.capacity} khách', overflow: TextOverflow.ellipsis)),
            ],
            onChanged: locked ? null : (v) => setState(() => _bed = v ?? _bed),
          ),
          const SizedBox(height: 18),
          const Text('Giá riêng cho phòng này (không bắt buộc)', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Để trống = dùng giá theo loại phòng (đổi ở Thêm → Bảng giá).',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 10),
          _opt4('Giá tháng', _m, base.month),
          _opt4('Giá ngày', _d, base.day),
          _opt4('Giá giờ đầu', _h1, base.hourFirst),
          _opt4('Giá mỗi giờ tiếp theo', _hn, base.hourNext),
          const SizedBox(height: 8),
          FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Đang lưu...' : 'Lưu')),
        ]),
      ),
    );
  }

  Widget _opt4(String label, TextEditingController c, int def) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: c,
          keyboardType: TextInputType.number,
          decoration: deco(label, hint: 'Mặc định ${money(def)}'),
          validator: _optValidator,
        ),
      );
}
