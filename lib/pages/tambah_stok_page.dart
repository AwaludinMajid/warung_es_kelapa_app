import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TambahStokPage extends StatefulWidget {
  const TambahStokPage({super.key});

  @override
  State<TambahStokPage> createState() => _TambahStokPageState();
}

class _TambahStokPageState extends State<TambahStokPage> {
  final nama = TextEditingController();
  final jumlah = TextEditingController();
  final hargaBeli = TextEditingController();
  final hargaJual = TextEditingController();

  String satuan = "buah";
  bool isLoading = false;

  Future<void> simpan() async {
    if (nama.text.trim().isEmpty ||
        jumlah.text.trim().isEmpty ||
        hargaBeli.text.trim().isEmpty ||
        hargaJual.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Semua field wajib diisi")),
      );
      return;
    }

    int? jml = int.tryParse(jumlah.text);
    int? beli = int.tryParse(hargaBeli.text);
    int? jual = int.tryParse(hargaJual.text);

    if (jml == null || beli == null || jual == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Jumlah dan Harga harus angka")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('stok').add({
        'nama_barang': nama.text.trim(),
        'jumlah': jml,
        'satuan': satuan,
        'harga_beli': beli,
        'harga_jual': jual,
        'created_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Stok berhasil ditambahkan")),
      );

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal simpan: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    nama.dispose();
    jumlah.dispose();
    hargaBeli.dispose();
    hargaJual.dispose();
    super.dispose();
  }

  InputDecoration input(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    );
  }

  Widget jarak() => const SizedBox(height: 12);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tambah Stok"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            TextField(
              controller: nama,
              decoration: input("Nama Barang"),
            ),
            jarak(),
            TextField(
              controller: jumlah,
              keyboardType: TextInputType.number,
              decoration: input("Jumlah"),
            ),
            jarak(),
            DropdownButtonFormField<String>(
              initialValue: satuan,
              decoration: input("Satuan"),
              items: const [
                DropdownMenuItem(value: "buah", child: Text("buah")),
                DropdownMenuItem(value: "gelas", child: Text("gelas")),
                DropdownMenuItem(value: "bungkus", child: Text("bungkus")),
                DropdownMenuItem(value: "liter", child: Text("liter")),
                DropdownMenuItem(value: "kg", child: Text("kg")),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() => satuan = val);
                }
              },
            ),
            jarak(),
            TextField(
              controller: hargaBeli,
              keyboardType: TextInputType.number,
              decoration: input("Harga Beli"),
            ),
            jarak(),
            TextField(
              controller: hargaJual,
              keyboardType: TextInputType.number,
              decoration: input("Harga Jual"),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: isLoading ? null : simpan,
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text("Simpan"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}