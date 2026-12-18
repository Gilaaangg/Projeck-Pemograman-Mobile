import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums.dart';

/// Model data user di Firestore
/// Collection: users
///
/// Role disimpan di Firestore (bukan hanya custom claims)
/// agar lebih fleksibel sesuai aturan bisnis
class UserModel {
  final String uid;
  final String email;
  final String namaLengkap;
  final String noTelepon;
  final UserRole role;
  final String? alamat;
  final String? fotoUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.namaLengkap,
    required this.noTelepon,
    required this.role,
    this.alamat,
    this.fotoUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Buat dari Firestore document
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      namaLengkap: data['nama_lengkap'] ?? '',
      noTelepon: data['no_telepon'] ?? '',
      role: UserRole.fromString(data['role'] ?? 'pelanggan'),
      alamat: data['alamat'],
      fotoUrl: data['foto_url'],
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Konversi ke Map untuk Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'nama_lengkap': namaLengkap,
      'no_telepon': noTelepon,
      'role': role.value,
      'alamat': alamat,
      'foto_url': fotoUrl,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }

  /// Copy with
  UserModel copyWith({
    String? email,
    String? namaLengkap,
    String? noTelepon,
    UserRole? role,
    String? alamat,
    String? fotoUrl,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid,
      email: email ?? this.email,
      namaLengkap: namaLengkap ?? this.namaLengkap,
      noTelepon: noTelepon ?? this.noTelepon,
      role: role ?? this.role,
      alamat: alamat ?? this.alamat,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isAdmin => role == UserRole.admin;
  bool get isPelanggan => role == UserRole.pelanggan;
}

