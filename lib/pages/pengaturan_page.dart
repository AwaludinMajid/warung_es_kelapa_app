import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  final _formKey = GlobalKey<FormState>();

  final namaWarung = TextEditingController();
  final slogan = TextEditingController();
  final alamat = TextEditingController();
  final telepon = TextEditingController();
  final jamBuka = TextEditingController();
  final mapEmbed = TextEditingController();

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadSetting();
  }

  ///  LOAD DATA 
  Future<void> loadSetting() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('settings')
          .doc('app')
          .get();

      if (doc.exists) {
        final data = doc.data();

        if (data != null) {
          namaWarung.text = data['nama_warung'] ?? '';
          slogan.text = data['slogan'] ?? '';
          alamat.text = data['alamat'] ?? '';
          telepon.text = data['no_wa'] ?? '';
          jamBuka.text = data['jam_buka'] ?? '';
          mapEmbed.text = data['map_embed'] ?? '';
        }
      }
    } catch (e) {
      debugPrint("ERROR LOAD PENGATURAN: $e");
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  ///  SAVE DATA 
  Future<void> saveSetting() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSaving = true);

    try {
      await FirebaseFirestore.instance
          .collection('settings')
          .doc('app')
          .set({
        'nama_warung': namaWarung.text.trim(),
        'slogan': slogan.text.trim(),
        'alamat': alamat.text.trim(),
        'no_wa': telepon.text.trim(),
        'jam_buka': jamBuka.text.trim(),
        'map_embed': mapEmbed.text.trim(),
        'updated_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Pengaturan berhasil disimpan"),
        ),
      );
    } catch (e) {
      debugPrint("ERROR SAVE PENGATURAN: $e");

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Terjadi kesalahan saat menyimpan"),
        ),
      );
    }

    if (mounted) {
      setState(() => isSaving = false);
    }
  }

  ///  FORM FIELD 
  Widget field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return "$label wajib diisi";
                }
                return null;
              }
            : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  ///  DISPOSE 
  @override
  void dispose() {
    namaWarung.dispose();
    slogan.dispose();
    alamat.dispose();
    telepon.dispose();
    jamBuka.dispose();
    mapEmbed.dispose();
    super.dispose();
  }

  ///  UI 
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Pengaturan Warung"),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            field("Nama Warung", namaWarung, required: true),
            field("Slogan", slogan),
            field("Alamat", alamat, maxLines: 3),
            field("Telepon / WhatsApp", telepon),
            field("Jam Buka", jamBuka),
            field("Google Maps Link", mapEmbed, maxLines: 2),

            const SizedBox(height: 10),

            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: isSaving ? null : saveSetting,
                child: isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text("Simpan Pengaturan"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}