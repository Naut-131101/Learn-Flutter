import '../models.dart';
import '../utils.dart';

class Charge {
  final int amount, units;
  final String note;
  const Charge(this.amount, this.units, this.note);
}

/// Toàn bộ logic tính tiền nằm ở đây (thuần Dart, không phụ thuộc UI/Firestore).
class Billing {
  // ---------- Hóa đơn tháng ----------
  /// Tổng = tiền phòng + (điện mới − cũ) × giá điện + (nước mới − cũ) × giá nước + phí dịch vụ
  static int total({
    required int roomPrice,
    required int elecOld,
    required int elecNew,
    required int waterOld,
    required int waterNew,
    required int elecRate,
    required int waterRate,
    required int serviceFee,
  }) =>
      roomPrice + (elecNew - elecOld) * elecRate + (waterNew - waterOld) * waterRate + serviceFee;

  static String? validateNew(int oldV, int? newV) {
    if (newV == null) return 'Nhập số nguyên';
    if (newV < oldV) return 'Phải ≥ chỉ số cũ ($oldV)';
    return null;
  }

  /// Hạn thanh toán của hóa đơn tháng M = ngày [dueDay] của tháng M+1.
  static DateTime dueDate(String month, int dueDay) {
    final y = int.parse(month.substring(0, 4));
    final m = int.parse(month.substring(4));
    return DateTime(y, m + 1, dueDay, 23, 59, 59);
  }

  // ---------- Thuê giờ / ngày ----------
  /// Làm tròn LÊN theo giờ: phần lẻ vượt 15 phút tính thêm 1 giờ; tối thiểu 1 giờ.
  static int billableHours(DateTime start, DateTime end) {
    final minutes = end.difference(start).inMinutes;
    if (minutes <= 0) return 1;
    var h = minutes ~/ 60;
    if (minutes % 60 > 15) h++;
    return h < 1 ? 1 : h;
  }

  /// Mỗi 24 giờ (làm tròn lên) tính 1 ngày; tối thiểu 1 ngày.
  static int billableDays(DateTime start, DateTime end) {
    final d = (end.difference(start).inMinutes / 1440).ceil();
    return d < 1 ? 1 : d;
  }

  /// Tiền thuê ngày/giờ tại thời điểm [end].
  static Charge charge(Stay s, DateTime end) {
    final p = s.price;
    if (s.rentalType == 'daily') {
      final d = billableDays(s.startAt, end);
      return Charge(p.day * d, d, '$d ngày × ${money(p.day)}');
    }
    final h = billableHours(s.startAt, end);
    var amount = h <= p.hourFirstCount ? p.hourFirst : p.hourFirst + (h - p.hourFirstCount) * p.hourNext;
    var note = h <= p.hourFirstCount
        ? '$h giờ (gói ${p.hourFirstCount} giờ đầu): ${money(p.hourFirst)}'
        : '${p.hourFirstCount} giờ đầu ${money(p.hourFirst)} + ${h - p.hourFirstCount} giờ × ${money(p.hourNext)}';
    // Giá giờ vượt giá ngày thì áp giá trọn ngày.
    final cap = p.day * ((h + 23) ~/ 24);
    if (p.day > 0 && amount > cap) {
      amount = cap;
      note += ' → áp giá trọn ngày ${money(cap)}';
    }
    return Charge(amount, h, note);
  }

  /// Số ngày còn lại của hợp đồng (âm = đã hết hạn). null nếu không phải thuê tháng.
  static int? contractDaysLeft(Stay s) {
    if (s.rentalType != 'monthly' || s.contractEnd == null) return null;
    return s.contractEnd!.difference(DateTime.now()).inDays;
  }
}
