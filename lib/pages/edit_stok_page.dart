import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditStokPage extends StatefulWidget {
  final String docId;

  const EditStokPage({super.key, required this.docId});

  @override
  State<EditStokPage> createState() => _EditStokPageState();
}

class _EditStokPageState extends State<EditStokPage> {

  final namaController = TextEditingController();
  final jumlahController = TextEditingController();
  final satuanController = TextEditingController();
  final hargaBeliController = TextEditingController();
  final hargaJualController = TextEditingController();

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('stok')
          .doc(widget.docId)
          .get();

      if (doc.exists) {
        final data = doc.data()!;

        namaController.text = data['nama_barang'] ?? '';
        jumlahController.text = data['jumlah'].toString();
        satuanController.text = data['satuan'] ?? '';
        hargaBeliController.text = data['harga_beli'].toString();
        hargaJualController.text = data['harga_jual'].toString();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal memuat data: $e")),
      );
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> save() async {

    if (namaController.text.trim().isEmpty ||
        jumlahController.text.trim().isEmpty ||
        hargaBeliController.text.trim().isEmpty ||
        hargaJualController.text.trim().isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Semua field wajib diisi")),
      );
      return;
    }

    int? jumlah = int.tryParse(jumlahController.text);
    int? beli = int.tryParse(hargaBeliController.text);
    int? jual = int.tryParse(hargaJualController.text);

    if (jumlah == null || beli == null || jual == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Jumlah & Harga harus angka")),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('stok')
          .doc(widget.docId)
          .update({
        'nama_barang': namaController.text.trim(),
        'jumlah': jumlah,
        'satuan': satuanController.text.trim(),
        'harga_beli': beli,
        'harga_jual': jual,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Data berhasil diperbarui")),
      );

      Navigator.pop(context, true);

    } catch (e) {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal menyimpan: $e")),
      );

    }
  }

  @override
  void dispose() {
    namaController.dispose();
    jumlahController.dispose();
    satuanController.dispose();
    hargaBeliController.dispose();
    hargaJualController.dispose();
    super.dispose();
  }

  Widget field(TextEditingController controller, String label,
      {TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Stok"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [

            field(namaController, "Nama Barang"),
            field(jumlahController, "Jumlah", type: TextInputType.number),
            field(satuanController, "Satuan"),
            field(hargaBeliController, "Harga Beli", type: TextInputType.number),
            field(hargaJualController, "Harga Jual", type: TextInputType.number),

            const SizedBox(height: 10),

            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: save,
                child: const Text("Simpan"),
              ),
            )
          ],
        ),
      ),
    );
  }
}