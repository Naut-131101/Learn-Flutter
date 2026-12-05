import 'package:flutter/material.dart';

// ====== Màu theo trạng thái (tự đổi theo sáng/tối) ======
class Tone {
  final Color bg, fg;
  const Tone(this.bg, this.fg);
}

Tone tone(BuildContext c, String k) {
  final d = Theme.of(c).brightness == Brightness.dark;
  switch (k) {
    case 'green':
      return d ? const Tone(Color(0xFF16382A), Color(0xFF7FD6A4)) : const Tone(Color(0xFFDDF3E6), Color(0xFF16794A));
    case 'orange':
      return d ? const Tone(Color(0xFF45300F), Color(0xFFFFC266)) : const Tone(Color(0xFFFFEFD0), Color(0xFF9A5B00));
    case 'red':
      return d ? const Tone(Color(0xFF481C19), Color(0xFFF5A29B)) : const Tone(Color(0xFFFCE4E1), Color(0xFFB3261E));
    case 'blue':
      return d ? const Tone(Color(0xFF16304A), Color(0xFF8DBDF2)) : const Tone(Color(0xFFE0EDFC), Color(0xFF1A5FB4));
    default:
      return d ? const Tone(Color(0xFF2A3331), Color(0xFFB4C2BF)) : const Tone(Color(0xFFE8EEEC), Color(0xFF51625F));
  }
}

/// Màu chấm trạng thái đậm.
Color dotColor(String k) {
  switch (k) {
    case 'green': return const Color(0xFF2E9E5B);
    case 'orange': return const Color(0xFFE08A00);
    case 'red': return const Color(0xFFD93025);
    case 'blue': return const Color(0xFF1E88E5);
    case 'primary': return const Color(0xFF0F766E);
    default: return const Color(0xFF90A4AE);
  }
}

Color cardColor(BuildContext c) {
  final cs = Theme.of(c).colorScheme;
  return Theme.of(c).brightness == Brightness.dark ? cs.surfaceContainerHigh : Colors.white;
}

PreferredSizeWidget appBarOf(BuildContext c, String title, {List<Widget>? actions}) => AppBar(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      actions: actions,
    );

/// Tiêu đề lớn đầu mỗi tab.
Widget tabHeader(BuildContext c, String title, {Widget? sub, List<Widget> trailing = const []}) {
  return Padding(
    padding: EdgeInsets.fromLTRB(16, MediaQuery.of(c).padding.top + 10, 12, 8),
    child: Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          if (sub != null) sub,
        ]),
      ),
      ...trailing,
    ]),
  );
}

// ====== Thẻ: nền phẳng, viền mảnh, bóng rất nhẹ, bo góc 18 ======
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding, margin;
  final VoidCallback? onTap, onLongPress;
  final Color? color;
  final Color? borderColor;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(18);
    return Padding(
      padding: margin,
      child: Container(
        decoration: BoxDecoration(
          color: color ?? cardColor(context),
          borderRadius: radius,
          border: Border.all(color: borderColor ?? cs.outlineVariant),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1))],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, onLongPress: onLongPress, child: Padding(padding: padding, child: child)),
        ),
      ),
    );
  }
}

Widget statusChip(BuildContext c, String text, String toneKey) {
  final t = tone(c, toneKey);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: TextStyle(color: t.fg, fontSize: 11.5, fontWeight: FontWeight.w700)),
  );
}

Widget iconBox(BuildContext c, IconData icon, String toneKey, {double size = 44}) {
  final t = tone(c, toneKey);
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(12)),
    child: Icon(icon, color: t.fg, size: size * 0.5),
  );
}

Widget infoRow(BuildContext c, IconData icon, String text, {int maxLines = 2}) => Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 15, color: Theme.of(c).colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(child: Text(text, maxLines: maxLines, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
      ]),
    );

Widget sectionTitle(BuildContext c, String text, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 4),
      child: Row(children: [
        Expanded(
          child: Text(text.toUpperCase(),
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: Theme.of(c).colorScheme.onSurfaceVariant)),
        ),
        if (trailing != null) trailing,
      ]),
    );

Widget emptyState(BuildContext c, IconData icon, String text) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 52, color: Theme.of(c).colorScheme.outline),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(c).colorScheme.onSurfaceVariant)),
        ]),
      ),
    );

Widget avatar(BuildContext c, String name, {double size = 28}) {
  final parts = name.trim().split(RegExp(r'\s+'));
  final ch = parts.isEmpty || parts.last.isEmpty ? '?' : parts.last[0].toUpperCase();
  const keys = ['green', 'orange', 'blue', 'red'];
  final t = tone(c, keys[ch.codeUnitAt(0) % keys.length]);
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: t.bg,
      shape: BoxShape.circle,
      border: Border.all(color: cardColor(c), width: 2),
    ),
    child: Text(ch, style: TextStyle(color: t.fg, fontWeight: FontWeight.w800, fontSize: size * 0.42)),
  );
}

Widget stackedAvatars(BuildContext c, List<String> names, {double size = 26}) {
  final n = names.length > 3 ? 3 : names.length;
  if (n == 0) return const SizedBox.shrink();
  return SizedBox(
    width: size + (n - 1) * (size * 0.65),
    height: size,
    child: Stack(children: [
      for (var i = 0; i < n; i++) Positioned(left: i * size * 0.65, child: avatar(c, names[i], size: size)),
    ]),
  );
}

/// Ô thống kê nhỏ (số lớn + nhãn).
Widget statTile(BuildContext c, String value, String label, {String? toneKey, VoidCallback? onTap}) {
  final color = toneKey == null ? null : tone(c, toneKey).fg;
  return Expanded(
    child: AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      onTap: onTap,
      child: Column(children: [
        FittedBox(
          child: Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: color)),
        ),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5)),
      ]),
    ),
  );
}

InputDecoration deco(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );

Widget numField(TextEditingController c, String label,
        {int min = 0, int? max, String? hint, void Function(String)? onChanged}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        onChanged: onChanged,
        decoration: deco(label, hint: hint),
        validator: (v) {
          final n = int.tryParse((v ?? '').trim());
          if (n == null || n < min || (max != null && n > max)) {
            return max == null ? 'Nhập số ≥ $min' : 'Nhập số từ $min đến $max';
          }
          return null;
        },
      ),
    );

Widget kv(String k, String v, {bool bold = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(k, style: TextStyle(fontWeight: bold ? FontWeight.w700 : null))),
        const SizedBox(width: 8),
        Flexible(
          child: Text(v,
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: color)),
        ),
      ]),
    );

/// Khung cảnh báo / lưu ý có màu.
Widget noteBox(BuildContext c, String toneKey, IconData icon, Widget child, {EdgeInsets margin = const EdgeInsets.symmetric(horizontal: 14, vertical: 5)}) {
  final t = tone(c, toneKey);
  return Padding(
    padding: margin,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(14)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: t.fg, size: 20),
        const SizedBox(width: 10),
        Expanded(child: DefaultTextStyle.merge(style: TextStyle(color: t.fg, fontSize: 12.5, fontWeight: FontWeight.w500), child: child)),
      ]),
    ),
  );
}
