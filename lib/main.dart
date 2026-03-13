import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'pages/admin_dashboard.dart';
import 'pages/karyawan/karyawan_dashboard.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; 
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await initializeDateFormatting('id_ID', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
  debugShowCheckedModeBanner: false,
  title: 'Warung Es Kelapa',
  home: HomePage(),

  localizationsDelegates: [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: [
    Locale('id'),
    Locale('en'),
  ],
);

  }
}


//  HOME PAGE 

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool isLoading = true;

  String namaWarung = "Warung Es Kelapa";
  String slogan = "Segar dan Nikmat";
  String alamat = "-";
  String jamBuka = "-";
  String telepon = "";
  String linkMaps = "";

  StreamSubscription<DocumentSnapshot>? _settingsSub;

  @override
  void initState() {
    super.initState();

    _settingsSub = FirebaseFirestore.instance
        .collection('settings')
        .doc('app')
        .snapshots()
        .listen((doc) {
      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;

        setState(() {
          namaWarung = data['nama_warung'] ?? namaWarung;
          slogan = data['slogan'] ?? slogan;
          alamat = data['alamat'] ?? alamat;
          jamBuka = data['jam_buka'] ?? jamBuka;
          telepon = data['no_wa'] ?? telepon;



          linkMaps = data['map_embed'] ?? linkMaps;
        });
      }
    });

    startApp();
  }

  Future<void> startApp() async {
    await autoLogin();
    if (!mounted) return;
    setState(() => isLoading = false);
  }

  Future<void> autoLogin() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;

    final uid = firebaseUser.uid;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!doc.exists) {
      await FirebaseAuth.instance.signOut();
      return;
    }

    final data = doc.data()!;
    final role = data['role'];
    final nama = data['nama_lengkap'] ?? '';

    if (!mounted) return;

    if (role == 'admin') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AdminDashboard(
            nama: nama,
            uid: uid,
          ),
        ),
      );
    } else if (role == 'karyawan') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => KaryawanDashboard(
            nama: nama,
            uid: uid,
          ),
        ),
      );
    }
  }

  Future<void> bukaMaps() async {
    if (linkMaps.isEmpty) return;

    final uri = Uri.tryParse(linkMaps);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _settingsSub?.cancel();
    super.dispose();
  }

  @override
Widget build(BuildContext context) {
  if (isLoading) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }

  return Scaffold(
    backgroundColor: Colors.grey[200],
    body: SingleChildScrollView(
      child: Column(
        children: [

          //  HEADER 
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 40),
            color: const Color(0xFF2F3E4E),
            child: Column(
              children: [
                Text(
                  namaWarung.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  slogan,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [

                //  LOKASI 
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.location_on,
                                color: Colors.blue),
                            SizedBox(width: 8),
                            Text(
                              "Lokasi Kami",
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        Text(
                          alamat,
                          style: const TextStyle(fontSize: 15),
                        ),
                        const SizedBox(height: 10),
                        if (linkMaps.isNotEmpty)
                          ElevatedButton.icon(
                            icon: const Icon(Icons.map),
                            label: const Text("Lihat di Google Maps"),
                            onPressed: bukaMaps,
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                //  HUBUNGI 
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.phone,
                                color: Colors.green),
                            SizedBox(width: 8),
                            Text(
                              "Hubungi Kami",
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        Text("Jam Operasional: $jamBuka"),
                        const SizedBox(height: 8),
                        if (telepon.isNotEmpty)
                          GestureDetector(
                            onTap: () async {
                              final uri =
                                  Uri.parse('tel:$telepon');
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri);
                              }
                            },
                            child: Text(
                              "Telepon / WA: $telepon",
                              style: const TextStyle(
                                color: Colors.blue,
                                decoration:
                                    TextDecoration.underline,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                //  LOGIN 
                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.person,
                                color: Colors.orange),
                            SizedBox(width: 8),
                            Text(
                              "Akses Admin / Karyawan",
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight:
                                      FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            child: const Text("Login Disini"),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const LoginPage(),
                                ),
                              );
                            },
                          ),
                        )
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
}

//
//  LOGIN PAGE 
//

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() =>
      _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController =
      TextEditingController();
  final passwordController =
      TextEditingController();

  bool isLoading = false;

  Future<void> login() async {
    final email =
        emailController.text.trim();
    final password =
        passwordController.text.trim();

    if (email.isEmpty ||
        password.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(
              content:
                  Text("Isi email & password")));
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential =
          await FirebaseAuth.instance
              .signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;

      final doc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get();

      if (!doc.exists) {
        await FirebaseAuth.instance
            .signOut();
        throw Exception(
            "User tidak ditemukan");
      }

      final data = doc.data()!;
      final role = data['role'];
      final nama =
          data['nama_lengkap'] ?? '';

      if (!mounted) return;

      if (role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                AdminDashboard(
              nama: nama,
              uid: uid,
            ),
          ),
        );
      } else if (role ==
          'karyawan') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                KaryawanDashboard(
              nama: nama,
              uid: uid,
            ),
          ),
        );
      } else {
        await FirebaseAuth.instance
            .signOut();
        throw Exception(
            "Role tidak valid");
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(
              content:
                  Text(e.message ??
                      "Login gagal")));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
              SnackBar(content: Text("$e")));
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: const Text("Login")),
      body: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 30),
            TextField(
              controller:
                  emailController,
              decoration:
                  const InputDecoration(
                labelText: "Email",
                border:
                    OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller:
                  passwordController,
              obscureText: true,
              decoration:
                  const InputDecoration(
                labelText: "Password",
                border:
                    OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    isLoading ? null : login,
                child: isLoading
                    ? const CircularProgressIndicator(
                        color:
                            Colors.white)
                    : const Text("Login"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
