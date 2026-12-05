import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/building_provider.dart';
import '../providers/room_provider.dart';
import '../providers/stay_provider.dart';
import '../utils.dart';
import '../widgets.dart';
import 'guest_widgets.dart';

/// Nhận phòng: chọn hình thức thuê, nhập khách (nhiều người), cọc, hợp đồng, biển số xe.
class CheckInScreen extends StatefulWidget {
  final Room room;
  const CheckInScreen({super.key, required this.room});
  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final _key = GlobalKey<FormState>();
  String _rental = 'monthly';
  final List<Guest> _guests = [];
  String? _repId;
  final _plates = TextEditingController();
  final _deposit = TextEditingController();
  final _months = TextEditingController(text: '6');
  final _elec = TextEditingController(text: '0');
  final _water = TextEditingController(text: '0');
  final _handover = TextEditingController();
  bool _depositTouched = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _deposit.text = context.read<RoomProvider>().priceOf(widget.room).month.toString();
  }

  @override
  void dispose() {
    _plates.dispose();
    _deposit.dispose();
    _months.dispose();
    _elec.dispose();
    _water.dispose();
    _handover.dispose();
    super.dispose();
  }

  void _setRental(String v) {
    setState(() {
      _rental = v;
      if (!_depositTouched) {
        final p = context.read<RoomProvider>().priceOf(widget.room);
        _deposit.text = (v == 'monthly' ? p.month : 0).toString();
      }
    });
  }

  Future<void> _addGuest() async {
    if (_guests.length >= widget.room.capacity) {
      showMsg(context, 'Phòng chỉ chứa tối đa ${widget.room.capacity} khách');
      return;
    }
    final g = await showGuestSheet(context);
    if (g == null) return;
    setState(() {
      _guests.add(g);
      _repId ??= g.id;
    });
  }

  Future<void> _editGuest(Guest g) async {
    final n = await showGuestSheet(context, initial: g);
    if (n == null) return;
    setState(() {
      final i = _guests.indexWhere((x) => x.id == g.id);
      if (i >= 0) _guests[i] = n;
    });
  }

  void _removeGuest(Guest g) {
    setState(() {
      _guests.removeWhere((x) => x.id == g.id);
      if (_repId == g.id) _repId = _guests.isEmpty ? null : _guests.first.id;
    });
  }

  Future<void> _submit() async {
    if (_guests.isEmpty) {
      showMsg(context, 'Cần nhập ít nhất 1 khách');
      return;
    }
    if (!_key.currentState!.validate()) return;
    final room = widget.room;
    final rp = context.read<RoomProvider>();
    final sp = context.read<StayProvider>();
    final now = DateTime.now();
    final months = int.tryParse(_months.text.trim()) ?? 6;
    final stay = Stay(
      roomId: room.id,
      roomName: room.name,
      buildingId: room.buildingId.isNotEmpty ? room.buildingId : context.read<BuildingProvider>().currentId,
      rentalType: _rental,
      startAt: now,
      contractEnd: _rental == 'monthly' ? DateTime(now.year, now.month + months, now.day) : null,
      guests: _guests.map((g) => g.copyWith(isRep: g.id == _repId)).toList(),
      plates: _plates.text.trim(),
      deposit: int.tryParse(_deposit.text.trim()) ?? 0,
      handover: _handover.text.trim(),
      startElec: int.tryParse(_elec.text.trim()) ?? 0,
      startWater: int.tryParse(_water.text.trim()) ?? 0,
      capacity: room.capacity,
      price: rp.priceOf(room),
    );
    setState(() => _saving = true);
    try {
      await sp.checkIn(room.id, stay);
      if (!mounted) return;
      showMsg(context, 'Đã cho thuê phòng ${room.name}');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showMsg(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final p = context.watch<RoomProvider>().priceOf(room);
    final bt = bedTypeOf(room.bedType);

    return Scaffold(
      appBar: appBarOf(context, 'Cho thuê ${room.name}'),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          sectionTitle(context, 'Hình thức thuê'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'monthly', label: Text('Tháng'), icon: Icon(Icons.calendar_month)),
                ButtonSegment(value: 'daily', label: Text('Ngày'), icon: Icon(Icons.today)),
                ButtonSegment(value: 'hourly', label: Text('Giờ'), icon: Icon(Icons.schedule)),
              ],
              selected: {_rental},
              onSelectionChanged: (s) => _setRental(s.first),
            ),
          ),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${bt.label} • ${bt.desc}', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              if (_rental == 'monthly') kv('Giá tháng', money(p.month)),
              if (_rental == 'daily') kv('Giá ngày', money(p.day)),
              if (_rental == 'hourly') ...[
                kv('${p.hourFirstCount} giờ đầu', money(p.hourFirst)),
                kv('Mỗi giờ tiếp theo', money(p.hourNext)),
              ],
              const SizedBox(height: 4),
              Text('Giá được chốt tại thời điểm nhận phòng.',
                  style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ]),
          ),
          sectionTitle(context, 'Khách thuê (${_guests.length}/${room.capacity})',
              trailing: TextButton.icon(onPressed: _addGuest, icon: const Icon(Icons.person_add_alt), label: const Text('Thêm'))),
          if (_guests.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Chưa có khách. Bấm "Thêm" để nhập họ tên, SĐT, CCCD/hộ chiếu, địa chỉ.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ),
          for (final g in _guests)
            AppCard(
              child: guestTile(
                context,
                g.copyWith(isRep: g.id == _repId),
                trailing: PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit') _editGuest(g);
                    if (v == 'rep') setState(() => _repId = g.id);
                    if (v == 'del') _removeGuest(g);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Sửa')),
                    PopupMenuItem(value: 'rep', child: Text('Đặt làm đại diện')),
                    PopupMenuItem(value: 'del', child: Text('Xóa')),
                  ],
                ),
              ),
            ),
          sectionTitle(context, 'Thông tin thêm'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(children: [
              TextFormField(
                controller: _plates,
                textCapitalization: TextCapitalization.characters,
                decoration: deco('Biển số xe (không bắt buộc)', hint: 'VD: 59A1-123.45, 59X1-678.90'),
              ),
              const SizedBox(height: 10),
              numField(_deposit, 'Tiền đặt cọc (đ)', onChanged: (_) => _depositTouched = true),
              if (_rental == 'monthly') ...[
                numField(_months, 'Thời hạn hợp đồng (tháng)', min: 1, max: 60),
                Row(children: [
                  Expanded(child: numField(_elec, 'Số điện đầu (kWh)')),
                  const SizedBox(width: 10),
                  Expanded(child: numField(_water, 'Số nước đầu (m³)')),
                ]),
              ],
              TextFormField(
                controller: _handover,
                maxLines: 3,
                decoration: deco('Tình trạng / tài sản bàn giao (không bắt buộc)', hint: 'VD: 1 máy lạnh, 1 giường, 1 tủ; chìa khóa x2'),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: const Icon(Icons.key),
              label: Text(_saving ? 'Đang lưu...' : 'Xác nhận nhận phòng'),
            ),
          ),
        ]),
      ),
    );
  }
}
