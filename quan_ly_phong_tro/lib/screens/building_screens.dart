import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../nav.dart';
import '../providers/building_provider.dart';
import '../providers/room_provider.dart';
import '../utils.dart';
import '../widgets.dart';

/// Nút chọn nhà/khu hiện tại (hiện ở đầu các tab).
class BuildingChip extends StatelessWidget {
  const BuildingChip({super.key});

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => showBuildingSheet(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
        decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.home_work_outlined, size: 15, color: cs.onSecondaryContainer),
          const SizedBox(width: 5),
          Flexible(
            child: Text(bp.currentName,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: cs.onSecondaryContainer)),
          ),
          Icon(Icons.arrow_drop_down, size: 20, color: cs.onSecondaryContainer),
        ]),
      ),
    );
  }
}

Future<void> showBuildingSheet(BuildContext context) async {
  final bp = context.read<BuildingProvider>();
  final res = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (_) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Chọn nhà / khu', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
        ),
        for (final b in bp.buildings)
          ListTile(
            leading: Icon(b.id == bp.currentId ? Icons.radio_button_checked : Icons.radio_button_off),
            title: Text(b.name),
            subtitle: b.address.isEmpty ? null : Text(b.address),
            onTap: () => Navigator.pop(context, b.id),
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: const Text('Quản lý nhà / khu'),
          onTap: () => Navigator.pop(context, '__manage'),
        ),
      ]),
    ),
  );
  if (res == null || !context.mounted) return;
  if (res == '__manage') {
    pushPage(context, const BuildingsScreen());
  } else {
    bp.select(res);
  }
}

class BuildingsScreen extends StatelessWidget {
  const BuildingsScreen({super.key});

  Future<void> _edit(BuildContext c, {Building? b}) async {
    final r = await showDialog<List<String>>(context: c, builder: (_) => _BuildingDialog(b: b));
    if (r == null || !c.mounted) return;
    final bp = c.read<BuildingProvider>();
    if (b == null) {
      await run(c, () => bp.add(r[0], r[1]), success: 'Đã thêm nhà/khu');
    } else {
      await run(c, () => bp.update(Building(id: b.id, name: r[0], address: r[1])), success: 'Đã cập nhật');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final rp = context.watch<RoomProvider>();
    return Scaffold(
      appBar: appBarOf(context, 'Nhà / khu của tôi'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Thêm nhà/khu'),
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        for (final b in bp.buildings)
          AppCard(
            onTap: () => _edit(context, b: b),
            child: Row(children: [
              iconBox(context, Icons.home_work_outlined, b.id == bp.currentId ? 'green' : 'grey'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  Text(
                      '${rp.rooms.where((r) => r.buildingId == b.id || (r.buildingId.isEmpty && b.id == bp.firstId)).length} phòng'
                      '${b.address.isEmpty ? '' : ' • ${b.address}'}',
                      style: const TextStyle(fontSize: 12.5)),
                ]),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final has = rp.rooms.any((r) => r.buildingId == b.id || (r.buildingId.isEmpty && b.id == bp.firstId));
                  if (has) {
                    showMsg(context, 'Nhà này còn phòng, hãy xóa/chuyển phòng trước');
                    return;
                  }
                  if (bp.buildings.length <= 1) {
                    showMsg(context, 'Phải còn ít nhất 1 nhà');
                    return;
                  }
                  if (await confirm(context, 'Xóa "${b.name}"?', ok: 'Xóa') && context.mounted) {
                    await run(context, () => bp.delete(b.id), success: 'Đã xóa');
                  }
                },
              ),
            ]),
          ),
      ]),
    );
  }
}

class _BuildingDialog extends StatefulWidget {
  final Building? b;
  const _BuildingDialog({this.b});
  @override
  State<_BuildingDialog> createState() => _BuildingDialogState();
}

class _BuildingDialogState extends State<_BuildingDialog> {
  late final _name = TextEditingController(text: widget.b?.name);
  late final _addr = TextEditingController(text: widget.b?.address);

  @override
  void dispose() {
    _name.dispose();
    _addr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.b == null ? 'Thêm nhà / khu' : 'Sửa nhà / khu'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: _name, decoration: deco('Tên nhà/khu', hint: 'VD: Nhà trọ Hoa Mai')),
        const SizedBox(height: 10),
        TextField(controller: _addr, maxLines: 2, decoration: deco('Địa chỉ')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 44)),
          onPressed: () {
            if (_name.text.trim().isEmpty) return;
            Navigator.pop(context, [_name.text.trim(), _addr.text.trim()]);
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
