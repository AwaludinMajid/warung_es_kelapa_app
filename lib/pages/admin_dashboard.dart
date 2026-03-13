import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'pengaturan_page.dart';
import 'penjualan_page.dart';
import 'stok_page.dart';
import 'analisis_page.dart';
import 'kelola_user_page.dart';
import '../main.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDashboard extends StatefulWidget {
  final String nama;
  final String uid;

  const AdminDashboard({
    super.key,
    required this.nama,
    required this.uid,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int totalPenjualan = 0;
  int totalStok = 0;
  int totalUser = 0;
  int penjualanHariIni = 0;
  bool statsLoading = true;

  List<Map<String, dynamic>> sales7 = [];
  List<Map<String, dynamic>> topProducts = [];

  final currency = NumberFormat('#,###', 'id_ID');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) loadStats();
    });
  }

  Future<void> loadStats() async {
    try {
      if (mounted) setState(() => statsLoading = true);

      final penjualanSnapshot =
          await FirebaseFirestore.instance.collection('penjualan').get();

      final stokSnapshot =
          await FirebaseFirestore.instance.collection('stok').get();
      final stokTersedia = stokSnapshot.docs
          .where((doc) => ((doc['jumlah'] as num?)?.toInt() ?? 0) > 0)
          .length;

      final userSnapshot =
          await FirebaseFirestore.instance.collection('users').get();

      final now = DateTime.now();
      final Map<String, int> salesMap = {};
      for (int i = 6; i >= 0; i--) {
        final d =
            DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
        salesMap[DateFormat('yyyy-MM-dd').format(d)] = 0;
      }

      final Map<String, int> productCounts = {};

      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));
      int penjualanHariIniTotal = 0;

      for (var doc in penjualanSnapshot.docs) {
        try {
          final data = doc.data();
          final Timestamp ts = data['tanggal'] as Timestamp;
          final DateTime tanggal = ts.toDate();

          final key = DateFormat('yyyy-MM-dd').format(tanggal);
          final totalHarga = (data['total_harga'] as num?)?.toInt() ?? 0;

          if (salesMap.containsKey(key)) {
            salesMap[key] = (salesMap[key] ?? 0) + totalHarga;
            final items = (data['items'] as List?) ?? [];
            for (var item in items) {
              final name = (item['nama'] ?? '-').toString();
              final qty = (item['qty'] as num?)?.toInt() ?? 0;
              productCounts[name] = (productCounts[name] ?? 0) + qty;
            }
          }

          if (!tanggal.isBefore(today) && tanggal.isBefore(tomorrow)) {
            penjualanHariIniTotal += totalHarga;
          }
        } catch (e) {
          debugPrint('DEBUG: Error processing penjualan doc: $e');
        }
      }

      final List<Map<String, dynamic>> sales7List = [];
      for (var entry in salesMap.entries) {
        final dt = DateFormat('yyyy-MM-dd').parse(entry.key);
        sales7List.add({'date': dt, 'total': entry.value});
      }

      final topProductsList = productCounts.entries
          .map((e) => {'name': e.key, 'qty': e.value})
          .toList()
        ..sort((a, b) => (b['qty'] as int).compareTo(a['qty'] as int));

      if (!mounted) return;

      setState(() {
        totalPenjualan = penjualanSnapshot.docs.length;
        totalStok = stokTersedia;
        totalUser = userSnapshot.docs.length;
        penjualanHariIni = penjualanHariIniTotal;
        statsLoading = false;
        sales7 = sales7List;
        topProducts = topProductsList.cast<Map<String, dynamic>>();
      });
    } catch (e) {
      debugPrint('LOAD STATS ERROR: $e');
      if (mounted) setState(() => statsLoading = false);
    }
  }

  Widget statCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    await loadStats();
  }

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Yakin ingin logout?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Logout')),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const HomePage()), (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxY = sales7.isEmpty
        ? 0
        : sales7
            .map((e) => e['total'] as int)
            .fold<int>(0, (p, n) => n > p ? n : p);

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        leading: IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => _scaffoldKey.currentState?.openDrawer()),
        centerTitle: true,
        title: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.storefront),
          SizedBox(width: 8),
          Text('Warung Kelapa')
        ]),
        actions: [
          Padding(
              padding: const EdgeInsets.only(right: 12),
              child: CircleAvatar(
                  child: Text(widget.nama.isNotEmpty
                      ? widget.nama[0].toUpperCase()
                      : 'A')))
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              UserAccountsDrawerHeader(
                accountName: Text(widget.nama),
                accountEmail: Text(widget.uid),
                currentAccountPicture: CircleAvatar(
                    child: Text(widget.nama.isNotEmpty
                        ? widget.nama[0].toUpperCase()
                        : 'A')),
              ),
              ListTile(
                leading: const Icon(Icons.receipt),
                title: const Text('Penjualan'),
                onTap: () {
                  Navigator.pop(context);
                  openPage(const PenjualanPage());
                },
              ),
              ListTile(
                leading: const Icon(Icons.inventory_2),
                title: const Text('Stok Barang'),
                onTap: () {
                  Navigator.pop(context);
                  openPage(const StokPage());
                },
              ),
              ListTile(
                leading: const Icon(Icons.bar_chart),
                title: const Text('Analisis'),
                onTap: () {
                  Navigator.pop(context);
                  openPage(const AnalisisPage());
                },
              ),
              ListTile(
                leading: const Icon(Icons.people_alt),
                title: const Text('Kelola User'),
                onTap: () {
                  Navigator.pop(context);
                  openPage(const KelolaUserPage());
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('Pengaturan'),
                onTap: () {
                  Navigator.pop(context);
                  openPage(const PengaturanPage());
                },
              ),
              const Spacer(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () {
                  Navigator.pop(context);
                  logout();
                },
              ),
            ],
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: loadStats,
        child: ListView(
          padding: const EdgeInsets.all(14),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Dashboard Admin',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text('Admin Warung', style: TextStyle(color: Colors.grey[700])),
            ]),
            const SizedBox(height: 12),
            const Text('Statistik',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            if (statsLoading)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(strokeWidth: 2)))
            else
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  statCard('Total Transaksi', '$totalPenjualan',
                      Icons.shopping_cart, Colors.blue),
                  statCard('Stok Tersedia', '$totalStok', Icons.inventory,
                      Colors.green),
                  statCard(
                      'Total User', '$totalUser', Icons.people, Colors.orange),
                  statCard(
                      'Penjualan Hari Ini',
                      'Rp ${currency.format(penjualanHariIni)}',
                      Icons.attach_money,
                      Colors.red),
                ],
              ),

            const SizedBox(height: 20),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(children: [
                        Icon(Icons.show_chart),
                        SizedBox(width: 8),
                        Text('Penjualan 7 Hari Terakhir',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16))
                      ]),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 240,
                        child: sales7.isEmpty
                            ? Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                    color: Colors.purple.shade50,
                                    borderRadius: BorderRadius.circular(6)),
                                child: const Center(
                                    child: Text(
                                        'Tidak ada data untuk 7 hari terakhir',
                                        style:
                                            TextStyle(color: Colors.purple))),
                              )
                            : LineChart(
                                LineChartData(
                                  gridData: const FlGridData(
                                      show: true, drawVerticalLine: false),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        interval: maxY == 0 ? 1 : (maxY / 4),
                                        reservedSize: 64,
                                        getTitlesWidget: (value, meta) =>
                                            Padding(
                                          padding:
                                              const EdgeInsets.only(right: 6),
                                          child: Text(
                                              'Rp ${NumberFormat('#,###', 'id_ID').format(value.toInt())}',
                                              style: const TextStyle(
                                                  fontSize: 10)),
                                        ),
                                      ),
                                    ),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 40,
                                        getTitlesWidget: (value, meta) {
                                          final idx = value.toInt();
                                          if (idx < 0 || idx >= sales7.length) {
                                            return const Text('');
                                          }
                                          final dt =
                                              sales7[idx]['date'] as DateTime;
                                          return Text(
                                              DateFormat('dd MMM').format(dt));
                                        },
                                      ),
                                    ),
                                    rightTitles: const AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false)),
                                    topTitles: const AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false)),
                                  ),
                                  lineBarsData: [
                                    LineChartBarData(
                                      spots: sales7
                                          .asMap()
                                          .entries
                                          .map((e) => FlSpot(
                                              e.key.toDouble(),
                                              (e.value['total'] as int)
                                                  .toDouble()))
                                          .toList(),
                                      isCurved: true,
                                      barWidth: 3,
                                      color: Colors.purple,
                                      belowBarData: BarAreaData(
                                          show: true,
                                          color:
                                              Colors.purple.withOpacity(0.18)),
                                      dotData: const FlDotData(show: true),
                                    ),
                                  ],
                                  minX: 0,
                                  maxX: (sales7.length - 1).toDouble(),
                                  minY: 0,
                                  maxY: maxY == 0 ? 10 : maxY.toDouble(),
                                ),
                              ),
                      ),
                    ]),
              ),
            ),

            const SizedBox(height: 20),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(children: [
                        Icon(Icons.star),
                        SizedBox(width: 8),
                        Text('Produk Terlaris',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16))
                      ]),
                      const SizedBox(height: 8),
                      const Divider(),
                      const SizedBox(height: 6),
                      if (topProducts.isEmpty)
                        Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                                'Tidak ada produk terlaris dalam 7 hari terakhir',
                                style: TextStyle(color: Colors.grey[700])))
                      else
                        ...topProducts
                            .take(5)
                            .toList()
                            .asMap()
                            .entries
                            .map((entry) {
                          final idx = entry.key;
                          final item = entry.value;
                          final rank = idx + 1;
                          final name = item['name'] ?? '-';
                          final qty = item['qty'] ?? 0;
                          final bg = rank == 1
                              ? Colors.yellow.shade100
                              : (rank == 2
                                  ? Colors.grey.shade200
                                  : Colors.orange.shade100);
                          return ListTile(
                            leading: CircleAvatar(
                                backgroundColor: bg,
                                child: Text(rank.toString())),
                            title: Text(name.toString()),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                  color: Colors.green.shade400,
                                  borderRadius: BorderRadius.circular(20)),
                              child: Text(
                                  '${NumberFormat('#,###', 'id_ID').format(qty)} terjual',
                                  style: const TextStyle(color: Colors.white)),
                            ),
                          );
                        }),
                    ]),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
