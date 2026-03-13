import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditUserPage extends StatefulWidget {
  final String uid;

  const EditUserPage({super.key, required this.uid});

  @override
  State<EditUserPage> createState() => _EditUserPageState();
}

class _EditUserPageState extends State<EditUserPage> {
  final TextEditingController username = TextEditingController();
  final TextEditingController nama = TextEditingController();

  String role = "karyawan";
  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadUser();
  }

  ///  LOAD DATA USER 
  Future<void> loadUser() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .get();

      if (!doc.exists) {
        if (!mounted) return;
        Navigator.pop(context);
        return;
      }

      final data = doc.data()!;

      username.text = data['username'] ?? '';
      nama.text = data['nama_lengkap'] ?? '';
      role = data['role'] ?? 'karyawan';

      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error load user: $e");
    }
  }

  ///  UPDATE USER 
  Future<void> updateUser() async {
    if (username.text.trim().isEmpty || nama.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Semua field wajib diisi")),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final cleanUsername = username.text.trim().toLowerCase();

      /// CEK DUPLIKAT USERNAME
      final cek = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: cleanUsername)
          .get();

      final duplicate = cek.docs.any((doc) => doc.id != widget.uid);

      if (duplicate) {
        setState(() {
          isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Username sudah digunakan")),
        );
        return;
      }

      /// UPDATE DATA
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .update({
        'username': cleanUsername,
        'nama_lengkap': nama.text.trim(),
        'role': role,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User berhasil diperbarui")),
      );

      Navigator.pop(context, true);
    } catch (e) {
      debugPrint("Error update user: $e");

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Terjadi kesalahan")),
      );
    }

    setState(() {
      isSaving = false;
    });
  }

  @override
  void dispose() {
    username.dispose();
    nama.dispose();
    super.dispose();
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
        title: const Text("Edit User"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            /// USERNAME
            TextField(
              controller: username,
              decoration: const InputDecoration(
                labelText: "Username",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),

            const SizedBox(height: 16),

            /// NAMA
            TextField(
              controller: nama,
              decoration: const InputDecoration(
                labelText: "Nama Lengkap",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.badge),
              ),
            ),

            const SizedBox(height: 16),

            /// ROLE
            DropdownButtonFormField<String>(
              initialValue: role,
              decoration: const InputDecoration(
                labelText: "Role",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.security),
              ),
              items: const [
                DropdownMenuItem(
                  value: "admin",
                  child: Text("Admin"),
                ),
                DropdownMenuItem(
                  value: "karyawan",
                  child: Text("Karyawan"),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  role = value!;
                });
              },
            ),

            const SizedBox(height: 24),

            /// BUTTON UPDATE
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: isSaving ? null : updateUser,
                child: isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Update User"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}