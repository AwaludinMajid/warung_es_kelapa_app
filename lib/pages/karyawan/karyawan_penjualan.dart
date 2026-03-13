import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class KaryawanPenjualan extends StatefulWidget {
  final String nama;

  const KaryawanPenjualan({
    super.key,
    required this.nama,
  });

  @override
  State<KaryawanPenjualan> createState() => _KaryawanPenjualanState();
}

class _KaryawanPenjualanState extends State<KaryawanPenjualan> {
  List<Map<String, dynamic>> barangList = [];
  List<Map<String, dynamic>> cart = [];

  bool loading = true;
  String search = "";

  final rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    loadBarang();
  }

  ///  LOAD DATA BARANG 
  Future<void> loadBarang() async {
    setState(() => loading = true);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('stok')
          .where('jumlah', isGreaterThan: 0)
          .get();

      List<Map<String, dynamic>> data = snapshot.docs.map((doc) {
        final d = doc.data();

        return {
          "id": doc.id,
          "nama_barang": d["nama_barang"] ?? "",
          "harga_jual": (d["harga_jual"] as num?)?.toInt() ?? 0,
          "jumlah": (d["jumlah"] as num?)?.toInt() ?? 0,
        };
      }).toList();

      /// SEARCH
      if (search.isNotEmpty) {
        data = data
            .where((item) => item["nama_barang"]
                .toLowerCase()
                .contains(search.toLowerCase()))
            .toList();
      }

      /// SORT NAMA
      data.sort((a, b) =>
          a["nama_barang"].compareTo(b["nama_barang"]));

      barangList = data;
    } catch (e) {
      debugPrint("ERROR LOAD BARANG : $e");
      _showMessage("Gagal memuat data barang");
    }

    if (!mounted) return;

    setState(() => loading = false);
  }

  ///  TAMBAH CART 
  void addToCart(Map barang) {
    final stok = barang["jumlah"] as int;

    final index =
        cart.indexWhere((e) => e["id"] == barang["id"]);

    setState(() {
      if (index != -1) {
        if (cart[index]["qty"] < stok) {
          cart[index]["qty"]++;
        } else {
          _showMessage("Stok tidak mencukupi");
        }
      } else {
        cart.add({
          "id": barang["id"],
          "nama": barang["nama_barang"],
          "harga": barang["harga_jual"],
          "qty": 1,
          "stok": stok
        });
      }
    });
  }

  ///  TAMBAH QTY 
  void increaseQty(int index) {
    final item = cart[index];

    if (item["qty"] < item["stok"]) {
      setState(() => item["qty"]++);
    } else {
      _showMessage("Stok tidak cukup");
    }
  }

  ///  KURANG QTY 
  void decreaseQty(int index) {
    if (cart[index]["qty"] > 1) {
      setState(() => cart[index]["qty"]--);
    } else {
      setState(() => cart.removeAt(index));
    }
  }

  ///  HAPUS ITEM 
  void removeItem(int index) {
    setState(() {
      cart.removeAt(index);
    });

    _showMessage("Item dihapus dari keranjang");
  }

  ///  EDIT QTY 
  void openQtyDialog(int index) {
    final item = cart[index];

    final controller =
        TextEditingController(text: item["qty"].toString());

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(item["nama"]),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            helperText: "Stok tersedia : ${item["stok"]}",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            child: const Text("Simpan"),
            onPressed: () {
              final qty =
                  int.tryParse(controller.text);

              if (qty == null || qty < 1) {
                _showMessage("Jumlah tidak valid");
                return;
              }

              if (qty > item["stok"]) {
                _showMessage("Stok tidak cukup");
                return;
              }

              setState(() => item["qty"] = qty);

              Navigator.pop(context);
            },
          )
        ],
      ),
    );
  }

  ///  TOTAL 
  int get totalHarga {
    return cart.fold(
        0,
        (sum, item) =>
            sum +
            (item["harga"] as int) *
                (item["qty"] as int));
  }

  ///  PROSES PENJUALAN 
  Future<void> prosesPenjualan() async {
    if (cart.isEmpty) return;

    final uid = FirebaseAuth.instance.currentUser!.uid;

    try {
      await FirebaseFirestore.instance
          .runTransaction((transaction) async {
        final penjualanRef = FirebaseFirestore
            .instance
            .collection("penjualan")
            .doc();

        Map<String, DocumentSnapshot> stokDocs = {};

        for (var item in cart) {
          final ref = FirebaseFirestore.instance
              .collection("stok")
              .doc(item["id"]);

          final snap = await transaction.get(ref);

          stokDocs[item["id"]] = snap;
        }

        for (var item in cart) {
          final snap = stokDocs[item["id"]];

          if (snap == null || !snap.exists) {
            throw Exception("Barang tidak ditemukan");
          }

          final stok = (snap["jumlah"] as num).toInt();

          if (stok < item["qty"]) {
            throw Exception(
                "Stok tidak cukup untuk ${item["nama"]}");
          }
        }

        for (var item in cart) {
          final ref = FirebaseFirestore.instance
              .collection("stok")
              .doc(item["id"]);

          final snap = stokDocs[item["id"]]!;
          final stok = (snap["jumlah"] as num).toInt();

          transaction.update(ref, {
            "jumlah": stok - item["qty"]
          });
        }

        transaction.set(penjualanRef, {
          "tanggal": Timestamp.now(),
          "total_harga": totalHarga,
          "userId": uid,
          "nama_karyawan": widget.nama,
          "items": cart.map((e) {
            return {
              "id_barang": e["id"],
              "nama": e["nama"],
              "harga": e["harga"],
              "qty": e["qty"],
              "subtotal": e["harga"] * e["qty"]
            };
          }).toList()
        });
      });

      if (!mounted) return;

      setState(() => cart.clear());

      await loadBarang();

      _showMessage("Penjualan berhasil");

      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      _showMessage("Error : $e");
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  /// ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Penjualan"),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator())
          : Column(
              children: [
                /// SEARCH
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: "Cari barang",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) {
                      search = v;
                      loadBarang();
                    },
                  ),
                ),

                /// LIST BARANG
                Expanded(
                  child: ListView.builder(
                    itemCount: barangList.length,
                    itemBuilder: (context, i) {
                      final b = barangList[i];

                      return ListTile(
                        title: Text(b["nama_barang"]),
                        subtitle: Text(
                          "${rupiah.format(b["harga_jual"])} | Stok ${b["jumlah"]}",
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                              Icons.add_shopping_cart),
                          onPressed: () => addToCart(b),
                        ),
                      );
                    },
                  ),
                ),

                /// CART
                Container(
                  color: Colors.grey[200],
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Keranjang",
                        style: TextStyle(
                            fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 10),

                      SizedBox(
                        height: 150,
                        child: ListView.builder(
                          itemCount: cart.length,
                          itemBuilder: (context, i) {
                            final item = cart[i];

                            final subtotal =
                                item["harga"] *
                                    item["qty"];

                            return Card(
                              child: ListTile(
                                title: Text(item["nama"]),
                                subtitle: Text(
                                    rupiah.format(subtotal)),
                                trailing: Row(
                                  mainAxisSize:
                                      MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                          Icons.remove),
                                      onPressed: () =>
                                          decreaseQty(i),
                                    ),
                                    GestureDetector(
                                      onTap: () =>
                                          openQtyDialog(i),
                                      child: Container(
                                        padding:
                                            const EdgeInsets
                                                .symmetric(
                                                horizontal: 10,
                                                vertical: 6),
                                        decoration: BoxDecoration(
                                            border: Border.all(
                                                color: Colors
                                                    .grey)),
                                        child: Text(
                                          item["qty"]
                                              .toString(),
                                          style: const TextStyle(
                                              fontWeight:
                                                  FontWeight
                                                      .bold),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                          Icons.add),
                                      onPressed: () =>
                                          increaseQty(i),
                                    ),

                                    /// TOMBOL HAPUS
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () =>
                                          removeItem(i),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        "Total : ${rupiah.format(totalHarga)}",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 10),

                      ElevatedButton(
                        onPressed: cart.isEmpty
                            ? null
                            : prosesPenjualan,
                        child: const Text(
                            "Proses Penjualan"),
                      )
                    ],
                  ),
                )
              ],
            ),
    );
  }
}