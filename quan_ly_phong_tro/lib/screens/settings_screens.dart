import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/invoice_provider.dart';
import '../providers/room_provider.dart';
import '../utils.dart';
import '../widgets.dart';

// ======================= BẢNG GIÁ THEO LOẠI PHÒNG =======================
class PricesScreen extends StatelessWidget {
  const PricesScreen({super.key});

  Future<void> _edit(BuildContext c, BedType b, Pricing p) async {
    final r = await showDialog<Map<String, int>>(
      context: c,
      builder: (_) => _NumbersDialog(title: 'Giá ${b.label}', fields: [
        _F('month', 'Giá tháng (đ)', p.month),
        _F('day', 'Giá ngày (đ)', p.day),
        _F('hourFirstCount', 'Số giờ trong gói giờ đầu', p.hourFirstCount, min: 1, max: 12),
        _F('hourFirst', 'Giá gói giờ đầu (đ)', p.hourFirst),
        _F('hourNext', 'Giá mỗi giờ tiếp theo (đ)', p.hourNext),
      ]),
    );
    if (r == null || !c.mounted) return;
    final rp = c.read<RoomProvider>();
    final all = Map<String, Pricing>.of(rp.prices);
    all[b.key] = Pricing(
      month: r['month']!,
      day: r['day']!,
      hourFirst: r['hourFirst']!,
      hourFirstCount: r['hourFirstCount']!,
      hourNext: r['hourNext']!,
    );
    await run(c, () => rp.savePrices(all), success: 'Đã lưu bảng giá (áp dụng cho lượt thuê mới)');
  }

  @override
  Widget build(BuildContext context) {
    final rp = context.watch<RoomProvider>();
    return Scaffold(
      appBar: appBarOf(context, 'Bảng giá loại phòng'),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        noteBox(context, 'blue', Icons.info_outline,
            const Text('Giá được chốt vào lượt thuê lúc nhận phòng. Đổi bảng giá chỉ áp dụng cho lượt thuê mới.')),
        for (final b in bedTypes)
          Builder(builder: (_) {
            final p = rp.prices[b.key] ?? defaultPricing[b.key]!;
            return AppCard(
              onTap: () => _edit(context, b, p),
              child: Row(children: [
                iconBox(context, Icons.bed_outlined, 'blue', size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${b.label} (${b.capacity} khách)', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('Tháng ${money(p.month)} • Ngày ${money(p.day)}\n${p.hourFirstCount}h đầu ${money(p.hourFirst)} • +${money(p.hourNext)}/h',
                        style: const TextStyle(fontSize: 12.5)),
                  ]),
                ),
                const Icon(Icons.edit_outlined, size: 18),
              ]),
            );
          }),
      ]),
    );
  }
}

// ======================= ĐIỆN NƯỚC & THANH TOÁN =======================
class RatesScreen extends StatefulWidget {
  const RatesScreen({super.key});
  @override
  State<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends State<RatesScreen> {
  final _key = GlobalKey<FormState>();
  late final Rates _r0 = context.read<InvoiceProvider>().rates;
  late final _elec = TextEditingController(text: _r0.elec.toString());
  late final _water = TextEditingController(text: _r0.water.toString());
  late final _service = TextEditingController(text: _r0.service.toString());
  late final _due = TextEditingController(text: _r0.dueDay.toString());
  late final _cap = TextEditingController(text: _r0.elecCap == 0 ? '' : _r0.elecCap.toString());
  late final _acc = TextEditingController(text: _r0.bankAcc);
  late final _holder = TextEditingController(text: _r0.bankName);
  late String _bin = banks.any((b) => b.bin == _r0.bankBin) ? _r0.bankBin : '';
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_elec, _water, _service, _due, _cap, _acc, _holder]) {
      c.dispose();
    }
    super.dispose();
  }

  int _i(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    if ((_bin.isEmpty) != (_acc.text.trim().isEmpty)) {
      showMsg(context, 'Hãy chọn ngân hàng và nhập số tài khoản (hoặc để trống cả hai)');
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<InvoiceProvider>().saveRates(Rates(
            elec: _i(_elec),
            water: _i(_water),
            service: _i(_service),
            dueDay: _i(_due),
            elecCap: _i(_cap),
            bankBin: _bin,
            bankAcc: _acc.text.trim(),
            bankName: _holder.text.trim().toUpperCase(),
          ));
      if (!mounted) return;
      showMsg(context, 'Đã lưu');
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
    final over = _i(_cap) > 0 && _i(_elec) > _i(_cap);
    return Scaffold(
      appBar: appBarOf(context, 'Điện nước & thanh toán'),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Đơn giá', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 10),
          numField(_elec, 'Giá điện thu của khách (đ/kWh)', onChanged: (_) => setState(() {})),
          numField(_water, 'Giá nước (đ/m³)'),
          numField(_service, 'Phí dịch vụ mặc định (đ/tháng)'),
          numField(_due, 'Hạn thanh toán (ngày trong tháng sau)', min: 1, max: 28),
          const SizedBox(height: 8),
          const Text('Đối chiếu theo luật', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 4),
          Text(
              'Chủ nhà bán điện/nước lại cho người thuê không được thu cao hơn giá nhà nước quy định (điện sinh hoạt không vượt giá bán lẻ bậc thang theo quy định hiện hành). '
              'Hãy nhập giá trần bạn tra từ biểu giá của EVN để app cảnh báo khi lập hóa đơn.',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 10),
          TextFormField(
            controller: _cap,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: deco('Giá trần điện (đ/kWh) — không bắt buộc'),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              final n = int.tryParse(t);
              return n == null || n < 0 ? 'Nhập số ≥ 0' : null;
            },
          ),
          if (over)
            noteBox(context, 'red', Icons.warning_amber_rounded, const Text('Giá điện đang cao hơn giá trần. Hóa đơn sẽ hiện cảnh báo.'),
                margin: const EdgeInsets.only(top: 10)),
          const SizedBox(height: 18),
          const Text('Tài khoản nhận tiền (để tạo mã QR)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _bin.isEmpty ? null : _bin,
            isExpanded: true,
            decoration: deco('Ngân hàng'),
            items: [for (final b in banks) DropdownMenuItem(value: b.bin, child: Text(b.name, overflow: TextOverflow.ellipsis))],
            onChanged: (v) => setState(() => _bin = v ?? ''),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _acc,
            keyboardType: TextInputType.number,
            decoration: deco('Số tài khoản'),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              return RegExp(r'^\d{6,19}$').hasMatch(t) ? null : 'Số tài khoản gồm 6–19 chữ số';
            },
          ),
          const SizedBox(height: 10),
          TextFormField(controller: _holder, textCapitalization: TextCapitalization.characters, decoration: deco('Tên chủ tài khoản')),
          const SizedBox(height: 20),
          FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Đang lưu...' : 'Lưu')),
        ]),
      ),
    );
  }
}

class _F {
  final String key, label;
  final int value, min;
  final int? max;
  const _F(this.key, this.label, this.value, {this.min = 0, this.max});
}

class _NumbersDialog extends StatefulWidget {
  final String title;
  final List<_F> fields;
  const _NumbersDialog({required this.title, required this.fields});
  @override
  State<_NumbersDialog> createState() => _NumbersDialogState();
}

class _NumbersDialogState extends State<_NumbersDialog> {
  final _key = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c = {
    for (final f in widget.fields) f.key: TextEditingController(text: f.value.toString()),
  };

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _key,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 6),
            for (final f in widget.fields) numField(_c[f.key]!, f.label, min: f.min, max: f.max),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 44)),
          onPressed: () {
            if (!_key.currentState!.validate()) return;
            Navigator.pop(context, {for (final f in widget.fields) f.key: int.parse(_c[f.key]!.text.trim())});
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
