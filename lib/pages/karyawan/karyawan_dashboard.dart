import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'karyawan_penjualan.dart';
import 'karyawan_stok.dart';
import 'karyawan_riwayat.dart';

class KaryawanDashboard extends StatefulWidget {
  final String nama;
  final String uid;

  const KaryawanDashboard({
    super.key,
    required this.nama,
    required this.uid,
  });

  @override
  State<KaryawanDashboard> createState() => _KaryawanDashboardState();
}

class _KaryawanDashboardState extends State<KaryawanDashboard> {
  bool isLoading = true;

  int totalTransaksi = 0;
  int totalPenjualan = 0;

  List<Map<String, dynamic>> stokKritis = [];

  final rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  ///  LOAD DASHBOARD 
  Future<void> loadDashboard() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      ///  PENJUALAN HARI INI 
      final penjualanSnapshot = await FirebaseFirestore.instance
          .collection('penjualan')
          .where('userId', isEqualTo: widget.uid)
          .get();

      final filteredDocs = penjualanSnapshot.docs.where((doc) {
        final tanggal = doc['tanggal'] as Timestamp?;
        if (tanggal == null) return false;

        final date = tanggal.toDate();
        return date.isAfter(startOfDay) && date.isBefore(endOfDay);
      }).toList();

      totalTransaksi = filteredDocs.length;

      totalPenjualan = filteredDocs.fold(
        0,
        (sum, doc) =>
            sum + ((doc['total_harga'] as num?)?.toInt() ?? 0),
      );

      ///  STOK KRITIS 
      final stokSnapshot = await FirebaseFirestore.instance
          .collection('stok')
          .where('jumlah', isLessThanOrEqualTo: 5)
          .orderBy('jumlah')
          .limit(10)
          .get();

      stokKritis =
          stokSnapshot.docs.map((e) => e.data()).toList();
    } catch (e) {
      debugPrint("ERROR DASHBOARD : $e");
    }

    if (!mounted) return;

    setState(() => isLoading = false);
  }

  ///  REFRESH 
  Future<void> refresh() async {
    await loadDashboard();
  }

  ///  LOGOUT 
  Future<void> logout() async {
    final confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Konfirmasi"),
        content: const Text("Yakin ingin logout?"),
        actions: [
          TextButton(
            child: const Text("Batal"),
            onPressed: () => Navigator.pop(context, false),
          ),
          ElevatedButton(
            child: const Text("Logout"),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/',
        (route) => false,
      );
    }
  }

  ///  UI 
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard Karyawan"),
        automaticallyImplyLeading: false,
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [

            /// HEADER
            Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  child: Icon(Icons.person),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Halo, ${widget.nama}",
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              ],
            ),

            const SizedBox(height: 20),

            /// CARD PENJUALAN
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [

                    const Row(
                      children: [
                        Icon(Icons.show_chart, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          "Penjualan Hari Ini",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    _rowData("Total Transaksi", "$totalTransaksi"),

                    const SizedBox(height: 10),

                    _rowData(
                      "Total Penjualan",
                      rupiah.format(totalPenjualan),
                      isMoney: true,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// STOK KRITIS
            if (stokKritis.isNotEmpty) ...[
              const Text(
                "⚠ Stok Hampir Habis",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),

              const SizedBox(height: 10),

              ...stokKritis.take(3).map((item) {
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.warning, color: Colors.red),
                    title: Text(item['nama_barang'] ?? '-'),
                    subtitle: Text(
                      "Sisa ${item['jumlah']} ${item['satuan']}",
                    ),
                  ),
                );
              }),

              const SizedBox(height: 20),
            ],

            /// MENU
            _menuButton(
              icon: Icons.point_of_sale,
              text: "Mulai Penjualan",
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        KaryawanPenjualan(nama: widget.nama),
                  ),
                );
                refresh();
              },
            ),

            const SizedBox(height: 12),

            _menuButton(
              icon: Icons.inventory,
              text: "Lihat Stok",
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const KaryawanStok(),
                  ),
                );
                refresh();
              },
            ),

            const SizedBox(height: 12),

            _menuButton(
              icon: Icons.history,
              text: "Riwayat Transaksi",
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const KaryawanRiwayat(),
                  ),
                );
                refresh();
              },
            ),

            const SizedBox(height: 12),

            _menuButton(
              icon: Icons.logout,
              text: "Logout",
              onTap: logout,
            ),
          ],
        ),
      ),
    );
  }

  ///  ROW DATA 
  Widget _rowData(String label, String value,
      {bool isMoney = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isMoney ? Colors.green : null,
          ),
        ),
      ],
    );
  }

  ///  MENU BUTTON 
  Widget _menuButton({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      icon: Icon(icon),
      label: Text(text),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onPressed: onTap,
    );
  }
}