import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class PenjualanPage extends StatefulWidget {
  const PenjualanPage({super.key});

  @override
  State<PenjualanPage> createState() => _PenjualanPageState();
}

class _PenjualanPageState extends State<PenjualanPage> {
  List<Map<String, dynamic>> data = [];

  DateTime startDate = DateTime.now();
  DateTime endDate = DateTime.now();

  int totalTransaksi = 0;
  int totalPendapatan = 0;
  int hariTransaksi = 0;
  int totalProduk = 0;

  bool loading = false;

  final currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final formatTanggal = DateFormat('dd MMM yyyy • HH:mm', 'id_ID');

  @override
  void initState() {
    super.initState();
    loadData();
  }

  ///  LOAD DATA FIRESTORE 
  Future<void> loadData() async {
    if (startDate.isAfter(endDate)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tanggal tidak valid")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final start = DateTime(startDate.year, startDate.month, startDate.day);
      final end = DateTime(endDate.year, endDate.month, endDate.day).add(const Duration(days: 1));

      final snapshot = await FirebaseFirestore.instance
          .collection('penjualan')
          .where('tanggal', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('tanggal', isLessThan: Timestamp.fromDate(end))
          .get();

      List<Map<String, dynamic>> tempData = [];

      int transaksi = 0;
      int pendapatan = 0;
      int produk = 0;

      Set<String> uniqueDays = {};

      for (var doc in snapshot.docs) {
        final d = doc.data();

        try {
          final Timestamp? ts = d['tanggal'];
          if (ts == null) continue;

          final DateTime tanggal = ts.toDate();

          // count transaksi per document
          transaksi++;

          final int totalHarga = (d['total_harga'] as num?)?.toInt() ?? 0;
          pendapatan += totalHarga;

          uniqueDays.add(DateFormat('yyyy-MM-dd').format(tanggal));

          final items = (d['items'] as List?) ?? [];

          int produkThis = 0;
          final List<Map<String, dynamic>> parsedItems = [];

          for (var item in items) {
            final map = Map<String, dynamic>.from(item);

            final int qty = (map['qty'] as num?)?.toInt() ?? 0;
            final int subtotal = (map['subtotal'] as num?)?.toInt() ?? 0;

            produk += qty;
            produkThis += qty;

            parsedItems.add({
              'nama': map['nama'] ?? '-',
              'qty': qty,
              'harga': (map['harga'] as num?)?.toInt() ?? 0,
              'subtotal': subtotal,
            });
          }

          tempData.add({
            'id': doc.id,
            'tanggal': tanggal,
            'total_harga': totalHarga,
            'nama_karyawan': d['nama_karyawan'] ?? '-',
            'items': parsedItems,
            'total_item_qty': produkThis,
          });
        } catch (e) {
          debugPrint("ERROR PARSE DATA: $e");
        }
      }

      tempData.sort((a, b) => (b['tanggal'] as DateTime).compareTo(a['tanggal'] as DateTime));

      if (!mounted) return;

      setState(() {
        data = tempData;
        totalTransaksi = transaksi;
        totalPendapatan = pendapatan;
        hariTransaksi = uniqueDays.length;
        totalProduk = produk;
        loading = false;
      });
    } catch (e) {
      debugPrint("LOAD DATA ERROR: $e");

      if (!mounted) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal memuat data")),
      );
    }
  }

  ///  DATE PICKER 
  Future<void> pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? startDate : endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('id'),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          startDate = picked;
        } else {
          endDate = picked;
        }
      });

      loadData();
    }
  }

  ///  DETAIL SHEET 
  void bukaDetail(Map<String, dynamic> tx) {
    final items = List<Map<String, dynamic>>.from(tx['items'] ?? []);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detail Penjualan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Text('Kasir: ${tx['nama_karyawan'] ?? '-'}'),
                Text('Waktu: ${formatTanggal.format(tx['tanggal'] as DateTime)}'),

                const SizedBox(height: 12),

                ...items.map((item) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item['nama'] ?? '-'),
                    subtitle: Text('${item['qty']} x ${currency.format(item['harga'] ?? 0)}'),
                    trailing: Text(currency.format(item['subtotal'] ?? 0)),
                  );
                }),

                const Divider(),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total (${tx['total_item_qty'] ?? 0} pcs)'),
                    Text(
                      currency.format(tx['total_harga'] ?? 0),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget summaryCard(String title, String value, IconData icon) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Icon(icon, size: 28, color: Colors.blue),
            const SizedBox(height: 5),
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

  ///  UI 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Data Penjualan"),
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                children: [
                  /// FILTER
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => pickDate(true),
                              child: Text(
                                "Dari: ${DateFormat('dd MMM yyyy','id_ID').format(startDate)}",
                              ),
                            ),
                          ),

                          Expanded(
                            child: TextButton(
                              onPressed: () => pickDate(false),
                              child: Text(
                                "Sampai: ${DateFormat('dd MMM yyyy','id_ID').format(endDate)}",
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  /// SUMMARY
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      summaryCard("Total Transaksi", "$totalTransaksi", Icons.shopping_cart),
                      summaryCard("Total Pendapatan", currency.format(totalPendapatan), Icons.attach_money),
                      summaryCard("Hari Transaksi", "$hariTransaksi", Icons.calendar_today),
                      summaryCard("Produk Terjual", "$totalProduk pcs", Icons.inventory),
                    ],
                  ),

                  const SizedBox(height: 10),

                  /// LIST DATA
                  if (data.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text("Tidak ada data"),
                      ),
                    )
                  else
                    ...data.map((e) {
                      final date = e['tanggal'] as DateTime;
                      final total = (e['total_harga'] as int?) ?? 0;

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 6),
                        child: ListTile(
                          onTap: () => bukaDetail(e),
                          leading: const Icon(
                            Icons.receipt_long,
                            color: Colors.blue,
                          ),
                          title: Text(
                            currency.format(total),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('${formatTanggal.format(date)}\nKasir: ${e['nama_karyawan'] ?? '-'}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('x${e['total_item_qty'] ?? 0}'),
                              const SizedBox(height: 4),
                              const Icon(Icons.arrow_forward_ios, size: 16),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
