import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/building_provider.dart';
import '../providers/invoice_provider.dart';
import '../services/docs.dart';
import '../utils.dart';
import '../widgets.dart';
import 'guest_widgets.dart';

/// Chi tiết hóa đơn (CHỈ ĐỌC): QR VietQR, chia sẻ, đánh dấu đã thu. Khách/giá là bản chụp lúc lập hóa đơn.
class InvoiceDetailScreen extends StatelessWidget {
  final String invoiceId;
  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  Widget build(BuildContext context) {
    final ip = context.watch<InvoiceProvider>();
    final bp = context.watch<BuildingProvider>();
    Invoice? inv;
    for (final i in ip.invoices) {
      if (i.id == invoiceId) inv = i;
    }
    if (inv == null) {
      return Scaffold(appBar: appBarOf(context, 'Hóa đơn'), body: emptyState(context, Icons.receipt_long, 'Không tìm thấy hóa đơn'));
    }
    final i = inv;
    final rates = ip.rates;
    final key = i.isPaid ? 'green' : i.isOverdue ? 'red' : 'orange';
    final label = i.isPaid ? 'Đã thanh toán' : i.isOverdue ? 'Quá hạn' : 'Chưa thanh toán';
    String houseName = bp.currentName;
    for (final b in bp.buildings) {
      if (b.id == i.buildingId) houseName = b.name;
    }
    final note = Docs.transferNote(i);
    final qr = i.isPaid ? null : vietQrUrl(rates, i.total, note);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: appBarOf(context, 'Hóa đơn phòng ${i.roomName}'),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        AppCard(
          child: Center(
            child: Column(children: [
              statusChip(context, label, key),
              const SizedBox(height: 8),
              Text(money(i.total), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              Text(i.isStay ? 'Thuê ${rentalLabel(i.rentalType).toLowerCase()}' : 'Tháng ${i.monthLabel}'),
            ]),
          ),
        ),

        // ----- QR chuyển khoản -----
        if (!i.isPaid)
          AppCard(
            child: Column(children: [
              if (qr != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    qr,
                    height: 260,
                    fit: BoxFit.contain,
                    loadingBuilder: (c, w, p) => p == null ? w : const SizedBox(height: 260, child: Center(child: CircularProgressIndicator())),
                    errorBuilder: (c, e, s) => const SizedBox(
                      height: 120,
                      child: Center(child: Text('Không tải được mã QR (cần internet).\nKhách vẫn chuyển khoản theo thông tin bên dưới.', textAlign: TextAlign.center)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('${bankName(rates.bankBin)} • ${rates.bankAcc}', style: const TextStyle(fontWeight: FontWeight.w700)),
                if (rates.bankName.isNotEmpty) Text(rates.bankName, style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 4),
                Text('Nội dung: $note', style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
              ] else
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Chưa cài tài khoản ngân hàng.\nVào Thêm → Điện nước & thanh toán để hiện mã QR.', textAlign: TextAlign.center),
                ),
            ]),
          ),

        AppCard(
          child: Column(children: [
            kv('Phòng', i.roomName),
            kv('Người đại diện', i.repName),
            if (i.isStay) ...[
              if (i.startAt != null) kv('Nhận phòng', fmtDateTime.format(i.startAt!)),
              if (i.endAt != null) kv('Trả phòng', fmtDateTime.format(i.endAt!)),
            ] else
              kv('Hạn thanh toán', fmtDate.format(i.dueDate)),
            if (i.isPaid && i.paidDate != null) kv('Ngày thu', fmtDate.format(i.paidDate!)),
          ]),
        ),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Chi tiết', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            if (i.isStay)
              Text(i.note)
            else ...[
              kv('Tiền phòng', money(i.roomPrice)),
              kv('Điện ${i.elecOld}→${i.elecNew} (${i.elecNew - i.elecOld} × ${money(i.elecRate)})', money(i.elecAmount)),
              kv('Nước ${i.waterOld}→${i.waterNew} (${i.waterNew - i.waterOld} × ${money(i.waterRate)})', money(i.waterAmount)),
              kv('Phí dịch vụ', money(i.serviceFee)),
            ],
            const Divider(),
            kv('Tổng cộng', money(i.total), bold: true),
          ]),
        ),

        // ----- Kiểm tra theo luật -----
        if (!i.isStay) ...[
          if (rates.elecCap > 0)
            noteBox(
              context,
              i.elecRate <= rates.elecCap ? 'green' : 'red',
              i.elecRate <= rates.elecCap ? Icons.check_circle_outline : Icons.warning_amber_rounded,
              Text(i.elecRate <= rates.elecCap
                  ? 'Giá điện ${money(i.elecRate)}/kWh ≤ giá trần ${money(rates.elecCap)}/kWh'
                  : 'Giá điện ${money(i.elecRate)}/kWh VƯỢT giá trần ${money(rates.elecCap)}/kWh'),
            ),
          if (i.evnElec > 0)
            noteBox(
              context,
              i.elecAmount <= i.evnElec ? 'green' : 'red',
              i.elecAmount <= i.evnElec ? Icons.check_circle_outline : Icons.warning_amber_rounded,
              Text(i.elecAmount <= i.evnElec
                  ? 'Tiền điện thu ${money(i.elecAmount)} ≤ hóa đơn EVN ${money(i.evnElec)}'
                  : 'Tiền điện thu ${money(i.elecAmount)} LỚN HƠN hóa đơn EVN ${money(i.evnElec)}'),
            ),
        ],

        sectionTitle(context, 'Khách (bản lưu lúc lập hóa đơn)'),
        for (final g in i.guests) AppCard(child: guestTile(context, g, full: false)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Row(children: [
            Icon(Icons.lock_outline, size: 16, color: cs.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(child: Text('Hóa đơn đã lưu, không thể chỉnh sửa thông tin.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: Docs.invoiceMessage(i, rates, houseName)));
                if (context.mounted) showMsg(context, 'Đã sao chép nội dung. Mở Zalo và dán để gửi khách');
              },
              icon: const Icon(Icons.share),
              label: const Text('Sao chép để gửi Zalo'),
            ),
            if (!i.isPaid) ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () async {
                  if (await confirm(context, 'Xác nhận đã thu ${money(i.total)}?') && context.mounted) {
                    await run(context, () => context.read<InvoiceProvider>().markPaid(i.id), success: 'Đã ghi nhận thanh toán');
                  }
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Đã thu tiền'),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}
