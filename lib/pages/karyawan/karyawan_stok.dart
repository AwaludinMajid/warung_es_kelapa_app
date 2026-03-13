import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class KaryawanStok extends StatefulWidget {
  const KaryawanStok({super.key});

  @override
  State<KaryawanStok> createState() => _KaryawanStokState();
}

class _KaryawanStokState extends State<KaryawanStok> {
  List<Map<String, dynamic>> stok = [];
  List<Map<String, dynamic>> filtered = [];
  bool isLoading = true;

  final rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    loadStok();
  }

  ///  LOAD DATA STOK 
  Future<void> loadStok() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('stok')
          .orderBy('nama_barang')
          .get();

      final data = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        stok = data;
        filtered = data;
        isLoading = false;
      });
    } catch (e) {
      debugPrint("ERROR LOAD STOK: $e");

      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Gagal memuat data stok"),
        ),
      );
    }
  }

  ///  SEARCH 
  void doSearch(String value) {
    setState(() {
      filtered = stok.where((item) {
        final nama =
            (item['nama_barang'] ?? '').toString().toLowerCase();
        return nama.contains(value.toLowerCase());
      }).toList();
    });
  }

  ///  REFRESH 
  Future<void> refresh() async {
    setState(() => isLoading = true);
    await loadStok();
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
        title: const Text("Stok Barang"),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            /// SEARCH
            TextField(
              decoration: InputDecoration(
                hintText: "Cari barang...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: doSearch,
            ),

            const SizedBox(height: 16),

            /// EMPTY
            if (filtered.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text("Tidak ada data stok"),
                ),
              ),

            /// LIST STOK
            ...filtered.map((item) {
              final jumlah =
                  (item['jumlah'] as num?)?.toInt() ?? 0;

              final harga =
                  (item['harga_jual'] as num?)?.toInt() ?? 0;

              final isLow = jumlah < 5;

              return Card(
                color: isLow ? Colors.orange.shade50 : null,
                child: ListTile(
                  leading: Icon(
                    Icons.inventory,
                    color:
                        isLow ? Colors.orange : Colors.blue,
                  ),
                  title: Text(
                    item['nama_barang']?.toString() ?? '-',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    "${item['satuan'] ?? '-'} • ${rupiah.format(harga)}",
                  ),
                  trailing: Text(
                    "Stok: $jumlah",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isLow
                          ? Colors.orange
                          : Colors.black,
                    ),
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