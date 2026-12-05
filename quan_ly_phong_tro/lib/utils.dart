import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models.dart';

class AppException implements Exception {
  final String message;
  AppException(this.message);
  @override
  String toString() => message;
}

final DateFormat fmtDate = DateFormat('dd/MM/yyyy');
final DateFormat fmtDateTime = DateFormat('HH:mm dd/MM/yyyy');

String money(num v) {
  final neg = v < 0 ? '-' : '';
  final t = v.round().abs().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');
  return '$neg${t}đ';
}

String monthLabel(String key) => '${key.substring(4)}/${key.substring(0, 4)}';
String monthKey(DateTime d) => '${d.year}${d.month.toString().padLeft(2, '0')}';

/// Danh sách n tháng gần nhất dạng 'yyyyMM', mới nhất đứng đầu.
List<String> lastMonths([int n = 12]) {
  final now = DateTime.now();
  return List.generate(n, (i) => monthKey(DateTime(now.year, now.month - i, 1)));
}

String newId() => DateTime.now().microsecondsSinceEpoch.toString();

String rentalLabel(String t) => t == 'daily' ? 'Theo ngày' : t == 'hourly' ? 'Theo giờ' : 'Theo tháng';
IconData rentalIcon(String t) =>
    t == 'daily' ? Icons.today : t == 'hourly' ? Icons.schedule : Icons.calendar_month;
String rentalTone(String t) => t == 'daily' ? 'blue' : t == 'hourly' ? 'orange' : 'green';

String durationText(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  return h > 0 ? '$h giờ $m phút' : '$m phút';
}

String weekdayVi(DateTime d) =>
    const ['Thứ hai', 'Thứ ba', 'Thứ tư', 'Thứ năm', 'Thứ sáu', 'Thứ bảy', 'Chủ nhật'][d.weekday - 1];

void showMsg(BuildContext c, String m) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));
}

Future<bool> confirm(BuildContext c, String msg, {String ok = 'Đồng ý'}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
      ],
    ),
  );
  return r ?? false;
}

/// Chạy một thao tác bất đồng bộ, tự bắt lỗi và hiện SnackBar.
Future<void> run(BuildContext c, Future<void> Function() f, {String? success}) async {
  try {
    await f();
    if (success != null && c.mounted) showMsg(c, success);
  } catch (e) {
    if (c.mounted) showMsg(c, e.toString());
  }
}

class Bank {
  final String bin, name;
  const Bank(this.bin, this.name);
}

/// Mã BIN ngân hàng dùng cho mã QR VietQR.
const banks = <Bank>[
  Bank('970436', 'Vietcombank'),
  Bank('970407', 'Techcombank'),
  Bank('970422', 'MB Bank'),
  Bank('970416', 'ACB'),
  Bank('970418', 'BIDV'),
  Bank('970415', 'VietinBank'),
  Bank('970405', 'Agribank'),
  Bank('970432', 'VPBank'),
  Bank('970423', 'TPBank'),
  Bank('970403', 'Sacombank'),
  Bank('970443', 'SHB'),
  Bank('970441', 'VIB'),
  Bank('970437', 'HDBank'),
  Bank('970448', 'OCB'),
  Bank('970426', 'MSB'),
  Bank('970431', 'Eximbank'),
];

String bankName(String bin) {
  for (final b in banks) {
    if (b.bin == bin) return b.name;
  }
  return '';
}

const expenseCategories = <String>[
  'Sửa chữa', 'Mua sắm', 'Điện nước chủ trả', 'Nhân công', 'Thuế, phí', 'Khác',
];

String issueLabel(String s) => s == 'done' ? 'Đã xong' : s == 'doing' ? 'Đang xử lý' : 'Mới báo';
String issueTone(String s) => s == 'done' ? 'green' : s == 'doing' ? 'blue' : 'orange';

String firstName(String? full) {
  final t = (full ?? '').trim();
  if (t.isEmpty) return 'bạn';
  return t.split(RegExp(r'\s+')).last;
}

/// Rút gọn tiền: 28.400.000 -> 28,4tr
String moneyShort(num v) {
  final a = v.abs();
  final s = v < 0 ? '-' : '';
  if (a >= 1000000000) return '$s${(a / 1000000000).toStringAsFixed(1).replaceAll('.', ',')}tỷ';
  if (a >= 1000000) return '$s${(a / 1000000).toStringAsFixed(1).replaceAll('.', ',')}tr';
  if (a >= 1000) return '$s${(a / 1000).round()}k';
  return '$s${a.round()}';
}

/// Bỏ dấu tiếng Việt (dùng cho nội dung chuyển khoản).
String noAccent(String s) {
  const from = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ'
      'ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴÈÉẸẺẼÊỀẾỆỂỄÌÍỊỈĨÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠÙÚỤỦŨƯỪỨỰỬỮỲÝỴỶỸĐ';
  const to = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd'
      'AAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOUUUUUUUUUUUYYYYYD';
  final b = StringBuffer();
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i >= 0 && i < to.length ? to[i] : ch);
  }
  return b.toString();
}

/// Link ảnh mã VietQR (cần internet). Trả null nếu chưa cấu hình ngân hàng.
String? vietQrUrl(Rates r, int amount, String note) {
  if (!r.hasBank) return null;
  final q = Uri(queryParameters: {
    'amount': amount.toString(),
    'addInfo': note,
    if (r.bankName.isNotEmpty) 'accountName': noAccent(r.bankName),
  }).query;
  return 'https://img.vietqr.io/image/${r.bankBin}-${r.bankAcc}-compact2.png?$q';
}
