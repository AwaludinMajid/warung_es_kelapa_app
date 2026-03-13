import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'tambah_user_page.dart';
import 'edit_user_page.dart';

class KelolaUserPage extends StatefulWidget {
  const KelolaUserPage({super.key});

  @override
  State<KelolaUserPage> createState() => _KelolaUserPageState();
}

class _KelolaUserPageState extends State<KelolaUserPage> {

  final userRef = FirebaseFirestore.instance.collection('users');

  Future<void> deleteUser(String uid) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == currentUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Tidak bisa menghapus akun yang sedang login"),
        ),
      );
      return;
    }

    try {
      await userRef.doc(uid).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User berhasil dihapus")),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  Color roleColor(String role) {
    if (role == "admin") {
      return Colors.blue;
    }
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Kelola User"),
      ),

      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TambahUserPage(),
            ),
          );
        },
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: userRef.snapshots(),
        builder: (context, snapshot) {

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Belum ada user"));
          }

          List docs = snapshot.data!.docs;

          /// SORT ADMIN DI ATAS
          docs.sort((a, b) {
            final roleA = (a.data() as Map<String, dynamic>)['role'] ?? '';
            final roleB = (b.data() as Map<String, dynamic>)['role'] ?? '';

            if (roleA == roleB) return 0;
            if (roleA == "admin") return -1;
            return 1;
          });

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: docs.length,
            itemBuilder: (context, i) {

              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;

              final uid = doc.id;

              final nama = data['nama_lengkap'] ?? "-";
              final username = data['username'] ?? "-";
              final role = data['role'] ?? "karyawan";

              return Card(
                child: ListTile(

                  leading: CircleAvatar(
                    child: Text(
                      nama.toString().isNotEmpty
                          ? nama.toString()[0].toUpperCase()
                          : "?",
                    ),
                  ),

                  title: Text(nama),

                  subtitle: Row(
                    children: [

                      Text(username),

                      const SizedBox(width: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: roleColor(role),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          role,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),

                    ],
                  ),

                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      /// EDIT
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () async {

                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditUserPage(uid: uid),
                            ),
                          );

                        },
                      ),

                      /// DELETE
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {

                          final confirm = await showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text("Hapus User"),
                              content: Text(
                                "Yakin ingin menghapus user $username ?",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text("Batal"),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  child: const Text("Hapus"),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            deleteUser(uid);
                          }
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
    );
  }
}