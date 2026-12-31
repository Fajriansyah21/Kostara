// Model data profil pengguna Kostara yang sesuai dengan tabel public.users di Supabase
class UserModel {
  // UUID pengguna dari auth.users sekaligus primary key public.users
  final String id;

  // Nama lengkap pengguna yang tampil di antarmuka aplikasi
  final String namaLengkap;

  // Alamat email pengguna untuk autentikasi dan komunikasi
  final String? email;

  // Nomor WhatsApp aktif milik pengguna
  final String? noHp;

  // Peran akses pengguna: 'admin' atau 'penyewa'
  final String role;

  // Konstruktor utama model pengguna
  const UserModel({
    required this.id,
    required this.namaLengkap,
    this.email,
    this.noHp,
    required this.role,
  });

  // Penanda apakah pengguna memiliki peran pengelola (admin)
  bool get isAdmin => role == 'admin';

  // Penanda apakah pengguna memiliki peran penyewa
  bool get isPenyewa => role == 'penyewa';

  // Pemetaan objek JSON dari respons Supabase ke instance UserModel
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      namaLengkap: (json['nama_lengkap'] ?? '').toString(),
      email: json['email']?.toString(),
      noHp: json['no_hp']?.toString(),
      role: (json['role'] ?? 'penyewa').toString(),
    );
  }

  // Mengubah objek UserModel kembali menjadi Map JSON
  Map<String, dynamic> toJson() => {
    'id': id,
    'nama_lengkap': namaLengkap,
    'email': email,
    'no_hp': noHp,
    'role': role,
  };
}
