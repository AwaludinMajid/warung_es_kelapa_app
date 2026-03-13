import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TambahUserPage extends StatefulWidget {
  const TambahUserPage({super.key});

  @override
  State<TambahUserPage> createState() => _TambahUserPageState();
}

class _TambahUserPageState extends State<TambahUserPage> {
  final username = TextEditingController();
  final password = TextEditingController();
  final nama = TextEditingController();

  String role = "karyawan";
  bool isLoading = false;

  /// LIST ROLE
  static const List<DropdownMenuItem<String>> roleItems = [
    DropdownMenuItem(value: "admin", child: Text("Admin")),
    DropdownMenuItem(value: "karyawan", child: Text("Karyawan")),
  ];

  ///  SIMPAN USER 
  Future<void> simpan() async {
    if (username.text.trim().isEmpty ||
        password.text.trim().isEmpty ||
        nama.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Semua field wajib diisi")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final cleanUsername = username.text.trim().split("@")[0];
      final email = "$cleanUsername@warung.com";
      final pass = password.text.trim();

      /// CEK USERNAME SUDAH ADA ATAU BELUM
      final check = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: cleanUsername)
          .get();

      if (check.docs.isNotEmpty) {
        throw Exception("Username sudah digunakan");
      }

      /// BUAT AKUN FIREBASE AUTH
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: pass,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Timeout. Periksa koneksi internet.');
        },
      );

      final uid = cred.user!.uid;

      /// SIMPAN DATA USER KE FIRESTORE
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
        'created_at': FieldValue.serverTimestamp(),
        'username': cleanUsername,
        'nama_lengkap': nama.text.trim(),
        'role': role,
      }).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Timeout saat menyimpan data.');
        },
      );

      if (!mounted) return;

      Navigator.pop(context, true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User berhasil ditambahkan")),
      );
    }

    /// ERROR FIREBASE AUTH
    on FirebaseAuthException catch (e) {
      String msg = "Gagal menambahkan user";

      if (e.code == 'email-already-in-use') {
        msg = "User sudah ada";
      } else if (e.code == 'weak-password') {
        msg = "Password minimal 6 karakter";
      } else if (e.code == 'invalid-email') {
        msg = "Format email tidak valid";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    }

    /// ERROR LAINNYA
    catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }

    finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  /// DISPOSE
  @override
  void dispose() {
    username.dispose();
    password.dispose();
    nama.dispose();
    super.dispose();
  }

  ///  UI 
  @override
  Widget build(BuildContext context) {
    const inputDecoration = InputDecoration(
      border: OutlineInputBorder(),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tambah User"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            /// USERNAME
            TextField(
              controller: username,
              enabled: !isLoading,
              decoration: inputDecoration.copyWith(
                labelText: "Username",
              ),
            ),

            const SizedBox(height: 12),

            /// PASSWORD
            TextField(
              controller: password,
              enabled: !isLoading,
              obscureText: true,
              decoration: inputDecoration.copyWith(
                labelText: "Password",
              ),
            ),

            const SizedBox(height: 12),

            /// NAMA
            TextField(
              controller: nama,
              enabled: !isLoading,
              decoration: inputDecoration.copyWith(
                labelText: "Nama Lengkap",
              ),
            ),

            const SizedBox(height: 12),

            /// ROLE
            DropdownButtonFormField<String>(
              initialValue: role,
              items: roleItems,
              onChanged: isLoading
                  ? null
                  : (val) {
                      if (val != null) {
                        setState(() => role = val);
                      }
                    },
              decoration: inputDecoration.copyWith(
                labelText: "Role",
              ),
            ),

            const SizedBox(height: 20),

            /// BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : simpan,
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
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