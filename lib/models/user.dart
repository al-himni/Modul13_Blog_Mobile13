// ============================================================
// MODEL USER
// ============================================================
// Model = cetakan data. JSON dari Laravel diubah menjadi objek Dart.
//
// Contoh JSON dari API:
// { "id": 1, "name": "Budi", "email": "budi@mail.com" }

class User {
  final int id;
  final String name;
  final String email;

  User({required this.id, required this.name, required this.email});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'email': email};
  factory User.fromMap(Map<String, dynamic> map) => User.fromJson(map);

  // Mengubah Map (JSON) menjadi objek User
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.parse(json['id'].toString()),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
    );
  }
}
