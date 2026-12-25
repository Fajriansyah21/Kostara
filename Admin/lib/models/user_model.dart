class UserModel {
  final int id;
  final String namaLengkap;
  final String? email;
  final String? noHp;
  final String role;

  const UserModel({
    required this.id,
    required this.namaLengkap,
    this.email,
    this.noHp,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    return UserModel(
      id: rawId is int ? rawId : int.tryParse(rawId.toString()) ?? 0,
      namaLengkap: (json['nama_lengkap'] ?? '').toString(),
      email: json['email']?.toString(),
      noHp: json['no_hp']?.toString(),
      role: (json['role'] ?? 'penyewa').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama_lengkap': namaLengkap,
    'email': email,
    'no_hp': noHp,
    'role': role,
  };
}
