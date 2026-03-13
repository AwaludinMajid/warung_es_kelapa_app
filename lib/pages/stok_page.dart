import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'tambah_stok_page.dart';
import 'edit_stok_page.dart';

class StokPage extends StatefulWidget {
  const StokPage({super.key});

  @override
  State<StokPage> createState() => _StokPageState();
}

class _StokPageState extends State<StokPage> {
  String search = "";
  final currency = NumberFormat('#,###', 'id_ID');

  final Set<String> selectedItems = {};
  final CollectionReference stokRef =
      FirebaseFirestore.instance.collection('stok');

  List<QueryDocumentSnapshot> currentDocs = [];

  ///  DELETE 

  Future<void> deleteItem(String id) async {
    final confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Hapus Barang"),
        content: const Text("Yakin ingin menghapus barang ini?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Batal")),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Hapus")),
        ],
      ),
    );

    if (confirm != true) return;

    await stokRef.doc(id).delete();
  }

  ///  STATUS 

  Widget stokStatus(int jumlah) {
    if (jumlah <= 2) {
      return const Text("KRITIS",
          style: TextStyle(color: Colors.red));
    } else if (jumlah <= 10) {
      return const Text("HAMPIR HABIS",
          style: TextStyle(color: Colors.orange));
    }
    return const SizedBox();
  }

  ///  SELECT ALL 

  void toggleSelectAll() {
    setState(() {
      if (selectedItems.length == currentDocs.length) {
        selectedItems.clear();
      } else {
        selectedItems.clear();
        for (var doc in currentDocs) {
          selectedItems.add(doc.id);
        }
      }
    });
  }

  ///  BULK UPDATE 

  Future<void> bulkUpdateStok() async {
    if (selectedItems.isEmpty) return;

    int tambah = 0;

    final result = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Tambah Stok"),
        content: TextField(
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: "Jumlah"),
          onChanged: (val) {
            tambah = int.tryParse(val) ?? 0;
          },
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal")),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, tambah),
              child: const Text("Update")),
        ],
      ),
    );

    if (result == null || result == 0) return;

    final batch = FirebaseFirestore.instance.batch();

    for (String id in selectedItems) {
      batch.update(stokRef.doc(id), {
        'jumlah': FieldValue.increment(result),
      });
    }

    await batch.commit();

    setState(() => selectedItems.clear());
  }

  ///  BULK DELETE 

  Future<void> bulkDeleteStok() async {
    if (selectedItems.isEmpty) return;

    final confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Hapus Barang"),
        content:
            Text("Hapus ${selectedItems.length} barang?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Batal")),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Hapus")),
        ],
      ),
    );

    if (confirm != true) return;

    final batch = FirebaseFirestore.instance.batch();

    for (String id in selectedItems) {
      batch.delete(stokRef.doc(id));
    }

    await batch.commit();

    setState(() => selectedItems.clear());
  }

  ///  UI 

  @override
  Widget build(BuildContext context) {
    final query = stokRef.orderBy('nama_barang');

    return Scaffold(
      appBar: AppBar(
        title: const Text("Data Stok"),
        actions: [
          IconButton(
            icon: const Icon(Icons.select_all),
            onPressed: toggleSelectAll,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const TambahStokPage()),
          );
        },
      ),
      body: Column(
        children: [
          /// SEARCH
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              decoration: const InputDecoration(
                hintText: "Cari nama barang...",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) {
                setState(() {
                  search = val.toLowerCase();
                });
              },
            ),
          ),

          /// ACTION BAR
          if (selectedItems.isNotEmpty)
            Container(
              color: Colors.blue.shade100,
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Dipilih ${selectedItems.length}",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text("Tambah"),
                        onPressed: bulkUpdateStok,
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.delete),
                        label: const Text("Hapus"),
                        onPressed: bulkDeleteStok,
                      ),
                      TextButton(
                        child: const Text("Batal"),
                        onPressed: () =>
                            setState(() => selectedItems.clear()),
                      ),
                    ],
                  )
                ],
              ),
            ),

          /// LIST
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: query.snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.where((doc) {
                  final data =
                      doc.data() as Map<String, dynamic>;

                  final nama =
                      data['nama_barang']
                          .toString()
                          .toLowerCase();

                  return nama.contains(search);
                }).toList();

                currentDocs = docs;

                if (docs.isEmpty) {
                  return const Center(
                      child: Text("Tidak ada data"));
                }

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final doc = docs[i];
                    final data =
                        doc.data() as Map<String, dynamic>;

                    final id = doc.id;

                    final nama = data['nama_barang'];
                    final jumlah = data['jumlah'] ?? 0;
                    final satuan = data['satuan'] ?? '';
                    final beli = data['harga_beli'] ?? 0;
                    final jual = data['harga_jual'] ?? 0;

                    final isSelected =
                        selectedItems.contains(id);

                    return Card(
                      color: isSelected
                          ? Colors.blue.shade50
                          : null,
                      child: ListTile(
                        leading: Checkbox(
                          value: isSelected,
                          onChanged: (v) {
                            setState(() {
                              if (v ?? false) {
                                selectedItems.add(id);
                              } else {
                                selectedItems.remove(id);
                              }
                            });
                          },
                        ),
                        title: Text(nama),
                        subtitle: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text("Stok: $jumlah $satuan"),
                            stokStatus(jumlah),
                            Text(
                                "Beli: Rp ${currency.format(beli)}"),
                            Text(
                                "Jual: Rp ${currency.format(jual)}"),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize:
                              MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        EditStokPage(
                                            docId: id),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete,
                                  color: Colors.red),
                              onPressed: () {
                                deleteItem(id);
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}