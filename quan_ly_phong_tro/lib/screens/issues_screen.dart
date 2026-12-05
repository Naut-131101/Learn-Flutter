import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../nav.dart';
import '../providers/building_provider.dart';
import '../providers/issue_provider.dart';
import '../providers/room_provider.dart';
import '../utils.dart';
import '../widgets.dart';
import 'building_screens.dart';

/// Sự cố & bảo trì: báo hỏng, theo dõi tiến độ, ghi chi phí sửa.
class IssuesScreen extends StatefulWidget {
  const IssuesScreen({super.key});
  @override
  State<IssuesScreen> createState() => _IssuesScreenState();
}

class _IssuesScreenState extends State<IssuesScreen> {
  String filter = 'active';

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final ip = context.watch<IssueProvider>();
    final rp = context.watch<RoomProvider>();
    final all = ip.all.where((i) => bp.owns(i.buildingId)).toList();
    final list = all.where((i) => filter == 'all' || (filter == 'active' ? !i.isDone : i.isDone)).toList();
    return Scaffold(
      appBar: appBarOf(context, 'Sự cố & bảo trì', actions: const [Padding(padding: EdgeInsets.only(right: 12), child: BuildingChip())]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final rooms = rp.rooms.where((r) => bp.owns(r.buildingId)).toList();
          if (rooms.isEmpty) {
            showMsg(context, 'Chưa có phòng để báo sự cố');
            return;
          }
          final r = await showModalBottomSheet<Room>(
            context: context,
            showDragHandle: true,
            builder: (_) => SafeArea(
              child: ListView(shrinkWrap: true, children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text('Chọn phòng', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                for (final r in rooms) ListTile(title: Text('Phòng ${r.name}'), onTap: () => Navigator.pop(context, r)),
              ]),
            ),
          );
          if (r != null && context.mounted) pushPage(context, IssueFormScreen(room: r));
        },
        icon: const Icon(Icons.add),
        label: const Text('Báo sự cố'),
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Wrap(spacing: 8, children: [
            for (final f in const [
              ['active', 'Đang xử lý'],
              ['done', 'Đã xong'],
              ['all', 'Tất cả'],
            ])
              ChoiceChip(label: Text(f[1]), selected: filter == f[0], onSelected: (_) => setState(() => filter = f[0])),
          ]),
        ),
        if (list.isEmpty) SizedBox(height: 260, child: emptyState(context, Icons.build_circle_outlined, 'Không có sự cố')),
        for (final i in list.reversed.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
          AppCard(
            onTap: () => pushPage(context, IssueFormScreen(issue: i)),
            child: Row(children: [
              iconBox(context, Icons.build_outlined, issueTone(i.status), size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('Phòng ${i.roomName} • ${fmtDate.format(i.createdAt)}${i.cost > 0 ? ' • ${money(i.cost)}' : ''}',
                      style: const TextStyle(fontSize: 12.5)),
                ]),
              ),
              statusChip(context, issueLabel(i.status), issueTone(i.status)),
            ]),
          ),
      ]),
    );
  }
}

/// Thêm mới (truyền [room]) hoặc xem/sửa (truyền [issue]).
class IssueFormScreen extends StatefulWidget {
  final Room? room;
  final Issue? issue;
  const IssueFormScreen({super.key, this.room, this.issue});
  @override
  State<IssueFormScreen> createState() => _IssueFormScreenState();
}

class _IssueFormScreenState extends State<IssueFormScreen> {
  final _key = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.issue?.title);
  late final _detail = TextEditingController(text: widget.issue?.detail);
  late final _cost = TextEditingController(text: (widget.issue?.cost ?? 0).toString());
  late String _status = widget.issue?.status ?? 'open';
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _detail.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final old = widget.issue;
    final room = widget.room;
    final bid = old?.buildingId.isNotEmpty == true
        ? old!.buildingId
        : (room?.buildingId.isNotEmpty == true ? room!.buildingId : context.read<BuildingProvider>().currentId);
    final i = Issue(
      id: old?.id ?? '',
      buildingId: bid,
      roomId: old?.roomId ?? room!.id,
      roomName: old?.roomName ?? room!.name,
      title: _title.text.trim(),
      detail: _detail.text.trim(),
      status: _status,
      cost: int.tryParse(_cost.text.trim()) ?? 0,
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    setState(() => _saving = true);
    try {
      await context.read<IssueProvider>().save(i);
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
    final name = widget.issue?.roomName ?? widget.room?.name ?? '';
    return Scaffold(
      appBar: appBarOf(context, widget.issue == null ? 'Báo sự cố phòng $name' : 'Sự cố phòng $name', actions: [
        if (widget.issue != null)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (await confirm(context, 'Xóa sự cố này?', ok: 'Xóa') && context.mounted) {
                final p = context.read<IssueProvider>();
                final nav = Navigator.of(context);
                await run(context, () => p.delete(widget.issue!.id), success: 'Đã xóa');
                nav.pop();
              }
            },
          ),
      ]),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _title,
            decoration: deco('Sự cố', hint: 'VD: Máy lạnh không mát, rò nước nhà vệ sinh'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Nhập nội dung sự cố' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _detail, maxLines: 3, decoration: deco('Mô tả thêm')),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'open', label: Text('Mới báo')),
              ButtonSegment(value: 'doing', label: Text('Đang xử lý')),
              ButtonSegment(value: 'done', label: Text('Đã xong')),
            ],
            selected: {_status},
            onSelectionChanged: (s) => setState(() => _status = s.first),
          ),
          const SizedBox(height: 14),
          numField(_cost, 'Chi phí sửa (đ) — ghi khi đã xong'),
          Text('Chi phí này nên nhập thêm ở mục Chi phí để vào báo cáo lợi nhuận.',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Đang lưu...' : 'Lưu')),
        ]),
      ),
    );
  }
}
