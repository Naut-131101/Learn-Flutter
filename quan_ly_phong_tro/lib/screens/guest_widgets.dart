import 'package:flutter/material.dart';
import '../models.dart';
import '../utils.dart';
import '../widgets.dart';

/// Bottom sheet nhập / sửa thông tin 1 khách. Trả về Guest hoặc null nếu hủy.
Future<Guest?> showGuestSheet(BuildContext c, {Guest? initial}) => showModalBottomSheet<Guest>(
      context: c,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _GuestSheet(initial: initial),
    );

class _GuestSheet extends StatefulWidget {
  final Guest? initial;
  const _GuestSheet({this.initial});
  @override
  State<_GuestSheet> createState() => _GuestSheetState();
}

class _GuestSheetState extends State<_GuestSheet> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _phone = TextEditingController(text: widget.initial?.phone);
  late final _idNo = TextEditingController(text: widget.initial?.idNumber);
  late final _addr = TextEditingController(text: widget.initial?.address);
  late final _nat = TextEditingController(text: widget.initial?.nationality);
  late String _idType = widget.initial?.idType ?? 'cccd';
  late bool _foreign = widget.initial?.foreign ?? false;
  DateTime? _visa;

  @override
  void initState() {
    super.initState();
    _visa = widget.initial?.visaExpiry;
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _idNo, _addr, _nat]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validId(String? v) {
    final t = (v ?? '').trim();
    if (_idType == 'cccd') {
      return RegExp(r'^\d{9}$|^\d{12}$').hasMatch(t) ? null : 'CCCD gồm 12 số (CMND cũ 9 số)';
    }
    return RegExp(r'^[A-Za-z0-9]{6,12}$').hasMatch(t) ? null : 'Số hộ chiếu 6–12 ký tự chữ/số';
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    Navigator.pop(
      context,
      Guest(
        id: widget.initial?.id ?? newId(),
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        idType: _foreign ? 'passport' : _idType,
        idNumber: _idNo.text.trim().toUpperCase(),
        address: _addr.text.trim(),
        isRep: widget.initial?.isRep ?? false,
        declared: widget.initial?.declared ?? false,
        foreign: _foreign,
        nationality: _foreign ? _nat.text.trim() : '',
        visaExpiry: _foreign ? _visa : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _key,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.initial == null ? 'Thêm khách' : 'Sửa thông tin khách',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: deco('Họ và tên'),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Nhập họ tên' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: deco('Số điện thoại'),
              validator: (v) => RegExp(r'^\d{9,11}$').hasMatch((v ?? '').trim()) ? null : 'SĐT gồm 9–11 số',
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Khách nước ngoài'),
              value: _foreign,
              onChanged: (v) => setState(() {
                _foreign = v;
                if (v) _idType = 'passport';
              }),
            ),
            if (_foreign) ...[
              TextFormField(
                controller: _nat,
                textCapitalization: TextCapitalization.words,
                decoration: deco('Quốc tịch'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Nhập quốc tịch' : null,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(_visa == null ? 'Chọn ngày hết hạn visa/thị thực' : 'Visa đến ${fmtDate.format(_visa!)}'),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _visa ?? DateTime.now().add(const Duration(days: 30)),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _visa = d);
                },
              ),
              const SizedBox(height: 10),
            ] else ...[
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'cccd', label: Text('CCCD')),
                  ButtonSegment(value: 'passport', label: Text('Hộ chiếu')),
                ],
                selected: {_idType},
                onSelectionChanged: (s) => setState(() => _idType = s.first),
              ),
              const SizedBox(height: 10),
            ],
            TextFormField(
              controller: _idNo,
              textCapitalization: TextCapitalization.characters,
              decoration: deco(_idType == 'cccd' && !_foreign ? 'Số CCCD' : 'Số hộ chiếu'),
              validator: _validId,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _addr,
              maxLines: 2,
              decoration: deco(_foreign ? 'Địa chỉ nước ngoài / nơi cư trú' : 'Địa chỉ thường trú'),
              validator: (v) => (v ?? '').trim().length < 5 ? 'Nhập địa chỉ' : null,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: const Text('Lưu')),
          ]),
        ),
      ),
    );
  }
}

/// 1 dòng hiển thị khách.
Widget guestTile(BuildContext c, Guest g, {Widget? trailing, bool full = true}) {
  return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    avatar(c, g.name, size: 38),
    const SizedBox(width: 10),
    Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (g.isRep) statusChip(c, 'Đại diện', 'green'),
          if (g.foreign) statusChip(c, 'Nước ngoài', 'blue'),
        ]),
        infoRow(c, Icons.phone, g.phone),
        infoRow(c, Icons.badge_outlined, '${g.idLabel}: ${full ? g.idNumber : g.maskedId}'),
        if (full) infoRow(c, Icons.home_outlined, g.address),
        if (full && g.foreign && g.visaExpiry != null)
          infoRow(c, Icons.flight_land, '${g.nationality} • visa đến ${fmtDate.format(g.visaExpiry!)}'),
      ]),
    ),
    if (trailing != null) trailing,
  ]);
}
