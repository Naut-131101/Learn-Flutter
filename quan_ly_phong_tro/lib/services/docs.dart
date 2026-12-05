import '../models.dart';
import '../utils.dart';

/// Sinh văn bản (hợp đồng, biên bản, tin nhắn hóa đơn, danh sách lưu trú) để xem / sao chép / dán vào Zalo.
/// Đây là MẪU THAM KHẢO, chủ trọ nên xem lại trước khi ký.
class Docs {
  static String _d(DateTime? d) => d == null ? '...' : fmtDate.format(d);

  static String _guestLine(Guest g) =>
      '${g.name} — ${g.idLabel}: ${g.idNumber}, SĐT: ${g.phone}\n   Địa chỉ thường trú: ${g.address}'
      '${g.foreign ? '\n   Quốc tịch: ${g.nationality}${g.visaExpiry == null ? '' : ', visa/thị thực đến ${_d(g.visaExpiry)}'}' : ''}';

  static String contract({
    required Stay s,
    required String owner,
    required String houseName,
    required String houseAddress,
    required int dueDay,
  }) {
    final rep = s.rep;
    final others = s.guests.where((g) => g != rep).toList();
    final b = StringBuffer();
    b.writeln('CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM');
    b.writeln('Độc lập - Tự do - Hạnh phúc');
    b.writeln('----------------');
    b.writeln('HỢP ĐỒNG THUÊ PHÒNG TRỌ');
    b.writeln('Hôm nay, ngày ${_d(s.startAt)}, tại $houseName${houseAddress.isEmpty ? '' : ' ($houseAddress)'}, chúng tôi gồm:');
    b.writeln();
    b.writeln('BÊN CHO THUÊ (Bên A): $owner');
    b.writeln();
    b.writeln('BÊN THUÊ (Bên B):');
    b.writeln(rep == null ? '...' : '1. ${_guestLine(rep)}');
    for (var i = 0; i < others.length; i++) {
      b.writeln('${i + 2}. ${_guestLine(others[i])}');
    }
    b.writeln();
    b.writeln('Hai bên thỏa thuận ký hợp đồng thuê phòng trọ theo Bộ luật Dân sự 2015, Luật Nhà ở 2023 với các điều khoản sau:');
    b.writeln();
    b.writeln('Điều 1. Phòng cho thuê');
    b.writeln('Bên A cho Bên B thuê phòng ${s.roomName} (${s.capacity > 0 ? 'sức chứa tối đa ${s.capacity} người' : ''}). Số người ở thực tế: ${s.guests.length} người, đã khai báo đầy đủ ở phần trên.');
    b.writeln();
    b.writeln('Điều 2. Thời hạn thuê');
    b.writeln('Từ ngày ${_d(s.startAt)} đến ngày ${_d(s.contractEnd)}. Hết hạn, hai bên thỏa thuận gia hạn hoặc thanh lý hợp đồng.');
    b.writeln();
    b.writeln('Điều 3. Giá thuê và thanh toán');
    b.writeln('- Giá thuê: ${money(s.price.month)}/tháng.');
    b.writeln('- Thanh toán định kỳ hằng tháng, chậm nhất ngày $dueDay của tháng sau.');
    b.writeln();
    b.writeln('Điều 4. Điện, nước và dịch vụ');
    b.writeln('- Điện, nước tính theo chỉ số công tơ/đồng hồ thực tế hằng tháng.');
    b.writeln('- Bên A chỉ thu tiền điện theo giá bán lẻ điện sinh hoạt do Nhà nước quy định, tổng tiền điện thu của Bên B không vượt quá số tiền trên hóa đơn tiền điện của đơn vị bán điện (Thông tư 60/2025/TT-BCT).');
    b.writeln('- Tiền nước và dịch vụ khác theo bảng giá công khai của Bên A.');
    b.writeln();
    b.writeln('Điều 5. Tiền đặt cọc');
    b.writeln('- Bên B đặt cọc ${money(s.deposit)}.');
    b.writeln('- Khi chấm dứt hợp đồng, Bên A hoàn lại tiền cọc sau khi trừ các khoản Bên B còn nợ (tiền thuê, điện, nước, hư hỏng do Bên B gây ra).');
    b.writeln();
    b.writeln('Điều 6. Quyền và nghĩa vụ của Bên A');
    b.writeln('- Bàn giao phòng đúng tình trạng thỏa thuận; bảo đảm an toàn điện, phòng cháy chữa cháy.');
    b.writeln('- Thực hiện thông báo lưu trú / hướng dẫn Bên B đăng ký tạm trú theo Luật Cư trú.');
    b.writeln('- Không giữ thẻ căn cước của Bên B.');
    b.writeln();
    b.writeln('Điều 7. Quyền và nghĩa vụ của Bên B');
    b.writeln('- Trả tiền đúng hạn; sử dụng phòng đúng mục đích; giữ gìn tài sản, vệ sinh chung.');
    b.writeln('- Cung cấp giấy tờ tùy thân đúng sự thật; không cho người ngoài danh sách ở qua đêm khi chưa báo Bên A.');
    b.writeln('- Không tàng trữ chất cháy nổ, chất cấm; tuân thủ nội quy nhà trọ.');
    b.writeln();
    b.writeln('Điều 8. Chấm dứt hợp đồng');
    b.writeln('Bên muốn chấm dứt trước hạn phải báo trước cho bên kia theo Điều 172 Luật Nhà ở 2023 (mặc định thỏa thuận: 30 ngày). Vi phạm thời hạn báo trước mà gây thiệt hại thì bồi thường.');
    b.writeln();
    b.writeln('Điều 9. Cam kết chung');
    b.writeln('Hai bên cam kết thực hiện đúng hợp đồng. Tranh chấp được giải quyết bằng thương lượng, nếu không được thì đưa ra Tòa án có thẩm quyền. Hợp đồng lập thành 02 bản có giá trị như nhau.');
    b.writeln();
    b.writeln('ĐẠI DIỆN BÊN A                       ĐẠI DIỆN BÊN B');
    b.writeln('(Ký, ghi rõ họ tên)                  (Ký, ghi rõ họ tên)');
    return b.toString();
  }

  static String handover({required Stay s, required String owner, required String houseName}) {
    final b = StringBuffer();
    b.writeln('BIÊN BẢN BÀN GIAO PHÒNG');
    b.writeln('----------------');
    b.writeln('Ngày bàn giao: ${fmtDateTime.format(s.startAt)}');
    b.writeln('Nhà/khu: $houseName — Phòng: ${s.roomName}');
    b.writeln('Bên giao (Bên A): $owner');
    b.writeln('Bên nhận (Bên B): ${s.repName}${s.rep == null ? '' : ' — ${s.rep!.idLabel} ${s.rep!.idNumber}'}');
    b.writeln();
    b.writeln('1. Chỉ số điện khi nhận phòng: ${s.startElec}');
    b.writeln('2. Chỉ số nước khi nhận phòng: ${s.startWater}');
    b.writeln('3. Tình trạng phòng và tài sản bàn giao:');
    b.writeln(s.handover.trim().isEmpty ? '   (chưa ghi — bổ sung ở mục Sửa thông tin thuê)' : '   ${s.handover.trim()}');
    b.writeln('4. Tiền đặt cọc đã nhận: ${money(s.deposit)}');
    b.writeln('5. Khi trả phòng, hai bên kiểm tra lại theo biên bản này; hư hỏng ngoài hao mòn thông thường do Bên B chịu trách nhiệm.');
    b.writeln();
    b.writeln('BÊN A (Ký, ghi rõ họ tên)            BÊN B (Ký, ghi rõ họ tên)');
    return b.toString();
  }

  static String invoiceMessage(Invoice i, Rates r, String houseName) {
    final b = StringBuffer();
    b.writeln('🧾 HÓA ĐƠN ${i.isStay ? rentalLabel(i.rentalType).toUpperCase() : 'THÁNG ${i.monthLabel}'}');
    b.writeln('$houseName — Phòng ${i.roomName}');
    b.writeln('Người đại diện: ${i.repName}');
    b.writeln();
    if (i.isStay) {
      b.writeln(i.note);
    } else {
      b.writeln('• Tiền phòng: ${money(i.roomPrice)}');
      b.writeln('• Điện ${i.elecOld}→${i.elecNew} (${i.elecNew - i.elecOld} số × ${money(i.elecRate)}): ${money(i.elecAmount)}');
      b.writeln('• Nước ${i.waterOld}→${i.waterNew} (${i.waterNew - i.waterOld} × ${money(i.waterRate)}): ${money(i.waterAmount)}');
      b.writeln('• Dịch vụ: ${money(i.serviceFee)}');
    }
    b.writeln();
    b.writeln('TỔNG CỘNG: ${money(i.total)}');
    if (!i.isStay) b.writeln('Hạn thanh toán: ${fmtDate.format(i.dueDate)}');
    if (r.hasBank) {
      b.writeln();
      b.writeln('Chuyển khoản: ${bankName(r.bankBin)} — ${r.bankAcc}${r.bankName.isEmpty ? '' : ' — ${r.bankName}'}');
      b.writeln('Nội dung: ${transferNote(i)}');
    }
    return b.toString();
  }

  static String transferNote(Invoice i) {
    final nameNoAccent = noAccent(i.repName);
    return '${i.roomName} ${i.isStay ? 'LUUTRU' : 'T${i.month.substring(4)}'} $nameNoAccent';
  }

  static String lodgingList(List<Stay> stays, {bool onlyUndeclared = true}) {
    final b = StringBuffer();
    b.writeln('DANH SÁCH KHÁCH LƯU TRÚ (${fmtDate.format(DateTime.now())})');
    var n = 0;
    for (final s in stays) {
      for (final g in s.guests) {
        if (onlyUndeclared && g.declared) continue;
        n++;
        b.writeln('$n. ${g.name}${g.foreign ? ' (nước ngoài)' : ''}');
        b.writeln('   ${g.idLabel}: ${g.idNumber} | SĐT: ${g.phone}');
        b.writeln('   Địa chỉ: ${g.address}');
        if (g.foreign) b.writeln('   Quốc tịch: ${g.nationality}${g.visaExpiry == null ? '' : ' | Visa đến ${fmtDate.format(g.visaExpiry!)}'}');
        b.writeln('   Phòng ${s.roomName} | Đến: ${fmtDateTime.format(s.startAt)}');
      }
    }
    if (n == 0) b.writeln('(không có khách cần khai báo)');
    return b.toString();
  }
}
