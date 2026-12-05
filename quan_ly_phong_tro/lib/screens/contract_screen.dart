import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/auth_provider.dart';
import '../providers/building_provider.dart';
import '../services/docs.dart';
import '../widgets.dart';
import '../utils.dart';

/// Hợp đồng thuê trọ + biên bản bàn giao sinh từ dữ liệu lượt thuê. Xem, sao chép, dán vào Zalo/Word để in.
class ContractScreen extends StatelessWidget {
  final Stay stay;
  const ContractScreen({super.key, required this.stay});

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final owner = context.read<AuthProvider>().user?.displayName ?? 'Chủ nhà trọ';
    Building? house;
    for (final b in bp.buildings) {
      if (b.id == stay.buildingId) house = b;
    }
    house ??= bp.current;
    final houseName = house?.name ?? 'Nhà trọ';
    final houseAddr = house?.address ?? '';
    final dueDay = 10;

    final contract = Docs.contract(s: stay, owner: owner, houseName: houseName, houseAddress: houseAddr, dueDay: dueDay);
    final handover = Docs.handover(s: stay, owner: owner, houseName: houseName);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Phòng ${stay.roomName}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
          bottom: const TabBar(tabs: [Tab(text: 'Hợp đồng'), Tab(text: 'Biên bản bàn giao')]),
        ),
        body: TabBarView(children: [
          _Doc(text: contract, name: 'hợp đồng'),
          _Doc(text: handover, name: 'biên bản'),
        ]),
      ),
    );
  }
}

class _Doc extends StatelessWidget {
  final String text, name;
  const _Doc({required this.text, required this.name});

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      noteBox(context, 'orange', Icons.info_outline,
          const Text('Đây là mẫu tham khảo tự sinh từ dữ liệu phòng. Hãy đọc lại và chỉnh sửa trước khi ký.')),
      AppCard(child: SelectableText(text, style: const TextStyle(height: 1.5, fontSize: 13.5))),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
        child: FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (context.mounted) showMsg(context, 'Đã sao chép $name');
          },
          icon: const Icon(Icons.copy),
          label: Text('Sao chép $name'),
        ),
      ),
    ]);
  }
}
