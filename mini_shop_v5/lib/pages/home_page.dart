import 'package:flutter/material.dart';
import '../auth/token_store.dart';
import 'login_page.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadProducts();
  }

  // 👇 ĐÃ SỬA ĐOẠN NÀY (từ dòng 20 đến dòng 39): Trả về dữ liệu mẫu thay vì gọi API
  Future<List<dynamic>> _loadProducts() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      {
        'name': 'Tai nghe Bluetooth MiniPods Pro',
        'imageUrl': 'https://picsum.photos/seed/headphone/400/400',
      },
      {
        'name': 'Bàn phím cơ không dây K2',
        'imageUrl': 'https://picsum.photos/seed/keyboard/400/400',
      },
      {
        'name': 'Chuột Gaming siêu nhẹ',
        'imageUrl': 'https://picsum.photos/seed/mouse/400/400',
      },
      {
        'name': 'Đồng hồ thông minh FitWatch',
        'imageUrl': 'https://picsum.photos/seed/watch/400/400',
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MiniShop'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            WidgetsBinding.instance.addPostFrameCallback((_) async {
              if ('${snapshot.error}'.contains('hết hạn')) {
                await TokenStore.clear();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                  (r) => false,
                );
              }
            });
            return Center(child: Text('${snapshot.error}'));
          }
          final products = snapshot.data ?? [];
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemCount: products.length,
            itemBuilder: (context, i) {
              final p = products[i] as Map<String, dynamic>;
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Image.network(
                        p['imageUrl'] ?? '',
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.image_not_supported),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        p['name'] ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}