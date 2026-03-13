class User {
  final int? id;
  final String username;
  final String password; // Simpan dalam bentuk hash
  final String role;
  final String namaLengkap;

  User({
    this.id,
    required this.username,
    required this.password,
    required this.role,
    required this.namaLengkap,
  });

  ///  UNTUK INSERT (tanpa id) 
  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'password': password,
      'role': role,
      'nama_lengkap': namaLengkap,
    };
  }

  ///  UNTUK READ DARI DATABASE 
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      username: map['username'],
      password: map['password'],
      role: map['role'],
      namaLengkap: map['nama_lengkap'],
    );
  }

  ///  COPY WITH (Optional Advanced) 
  User copyWith({
    int? id,
    String? username,
    String? password,
    String? role,
    String? namaLengkap,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      password: password ?? this.password,
      role: role ?? this.role,
      namaLengkap: namaLengkap ?? this.namaLengkap,
    );
  }

  @override
  String toString() {
    return 'User(id: $id, username: $username, role: $role, namaLengkap: $namaLengkap)';
  }
}
