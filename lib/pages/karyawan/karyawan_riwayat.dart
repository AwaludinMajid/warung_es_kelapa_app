import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class KaryawanRiwayat extends StatefulWidget {
  const KaryawanRiwayat({super.key});

  @override
  State<KaryawanRiwayat> createState() => _KaryawanRiwayatState();
}

class _KaryawanRiwayatState extends State<KaryawanRiwayat> {
  List<Map<String, dynamic>> transaksi = [];
  bool loading = true;

  final rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final formatTanggal =
      DateFormat('dd MMM yyyy • HH:mm', 'id_ID');

  @override
  void initState() {
    super.initState();
    loadData();
  }

  ///  LOAD DATA 
  Future<void> loadData() async {
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      final snapshot = await FirebaseFirestore.instance
          .collection('penjualan')
          .where('userId', isEqualTo: uid)
          .get();

      final now = DateTime.now();
      final startOfDay =
          DateTime(now.year, now.month, now.day);
      final endOfDay =
          startOfDay.add(const Duration(days: 1));

      final docs = snapshot.docs.toList();

      docs.retainWhere((doc) {
        final timestamp = doc['tanggal'] as Timestamp?;
        if (timestamp == null) return false;

        final date = timestamp.toDate();

        return date.isAfter(startOfDay) &&
            date.isBefore(endOfDay);
      });

      docs.sort((a, b) {
        final tA = a['tanggal'] as Timestamp?;
        final tB = b['tanggal'] as Timestamp?;

        if (tA == null || tB == null) return 0;

        return tB.compareTo(tA);
      });

      final data = docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        transaksi = data;
        loading = false;
      });
    } catch (e) {
      debugPrint("ERROR LOAD RIWAYAT: $e");

      if (!mounted) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Gagal memuat data transaksi"),
        ),
      );
    }
  }

  ///  HAPUS + KEMBALIKAN STOK 
  Future<void> hapusTransaksi(Map data) async {
    try {
      final docId = data["id"];
      final items = List<Map<String, dynamic>>.from(data["items"]);

      await FirebaseFirestore.instance
          .runTransaction((transaction) async {
        /// kembalikan stok
        for (var item in items) {
          final ref = FirebaseFirestore.instance
              .collection("stok")
              .doc(item["id_barang"]);

          final snap = await transaction.get(ref);

          if (snap.exists) {
            final stok =
                (snap["jumlah"] as num).toInt();

            transaction.update(ref, {
              "jumlah": stok + (item["qty"] as int)
            });
          }
        }

        /// hapus transaksi
        final penjualanRef = FirebaseFirestore.instance
            .collection("penjualan")
            .doc(docId);

        transaction.delete(penjualanRef);
      });

      await loadData();

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Transaksi berhasil dihapus"),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error : $e")),
      );
    }
  }

  ///  DETAIL TRANSAKSI 
  void bukaDetail(Map data) {
    final items =
        List<Map<String, dynamic>>.from(data["items"]);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Detail Penjualan",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),

              const SizedBox(height: 10),

              ...items.map((item) {
                return ListTile(
                  title: Text(item["nama"]),
                  subtitle: Text(
                      "${item["qty"]} x ${rupiah.format(item["harga"])}"),
                  trailing: Text(
                    rupiah.format(item["subtotal"]),
                  ),
                );
              }),

              const Divider(),

              const SizedBox(height: 10),

              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                ),
                icon: const Icon(Icons.delete),
                label: const Text("Hapus Transaksi"),
                onPressed: () {
                  Navigator.pop(context);

                  konfirmasiHapus(data);
                },
              ),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  ///  KONFIRMASI 
  Future<void> konfirmasiHapus(Map data) async {
    final ok = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Hapus Transaksi"),
        content: const Text(
            "Stok barang akan dikembalikan. Lanjutkan?"),
        actions: [
          TextButton(
            child: const Text("Batal"),
            onPressed: () => Navigator.pop(context, false),
          ),
          TextButton(
            child: const Text("Hapus"),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (ok == true) {
      hapusTransaksi(data);
    }
  }

  ///  REFRESH 
  Future<void> refresh() async {
    setState(() => loading = true);
    await loadData();
  }

  ///  RINGKASAN 
  /// Hitung total kuantitas dan omzet per barang dari transaksi yang sudah
  /// dimuat. Dipanggil saat user meminta ringkasan.
  void bukaRingkasan() {
    // agregasi berdasarkan id_barang (atau nama jika id tidak tersedia)
    final Map<String, Map<String, dynamic>> agregat = {};

    for (var t in transaksi) {
      final items = List<Map<String, dynamic>>.from(t['items'] ?? []);
      for (var item in items) {
        final key = item['id_barang']?.toString() ?? item['nama'];
        if (!agregat.containsKey(key)) {
          agregat[key] = {
            'nama': item['nama'],
            'qty': 0,
            'revenue': 0,
          };
        }
        agregat[key]!['qty'] += (item['qty'] as int);
        agregat[key]!['revenue'] +=
            ((item['subtotal'] as num).toInt());
      }
    }

    final summaryList = agregat.values.toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Ringkasan Barang Terjual",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 10),
              if (summaryList.isEmpty)
                const Text("Belum ada barang terjual untuk hari ini"),
              ...summaryList.map((row) {
                return ListTile(
                  title: Text(row['nama']),
                  subtitle: Text("Jumlah: ${row['qty']}"),
                  trailing: Text(rupiah.format(row['revenue'])),
                );
              }),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  ///  UI 
  @override
  Widget build(BuildContext context) {
    final hariIni = DateFormat(
      'dd MMM yyyy',
      'id_ID',
    ).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Text("Riwayat Hari Ini"),
            Text(
              hariIni,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ringkasan Barang Terjual',
            icon: const Icon(Icons.list_alt),
            onPressed: bukaRingkasan,
          ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : transaksi.isEmpty
              ? const Center(
                  child: Text("Belum ada transaksi"),
                )
              : RefreshIndicator(
                  onRefresh: refresh,
                  child: ListView.builder(
                    itemCount: transaksi.length,
                    itemBuilder: (context, i) {
                      final t = transaksi[i];

                      final total =
                          (t['total_harga'] as num?)
                                  ?.toInt() ??
                              0;

                      DateTime? tanggal;

                      if (t['tanggal'] != null &&
                          t['tanggal']
                              is Timestamp) {
                        tanggal =
                            (t['tanggal'] as Timestamp)
                                .toDate();
                      }

                      return Card(
                        margin:
                            const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6),
                        child: ListTile(
                          onTap: () => bukaDetail(t),
                          leading: const Icon(
                            Icons.receipt_long,
                            color: Colors.blue,
                          ),
                          title: Text(
                            rupiah.format(total),
                            style: const TextStyle(
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            tanggal != null
                                ? formatTanggal
                                    .format(
                                        tanggal)
                                : '-',
                          ),
                          trailing: const Icon(
                              Icons.arrow_forward_ios),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}