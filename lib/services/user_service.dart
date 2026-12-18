import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../config/firebase_config.dart';
import '../models/enums.dart';
import '../models/user_model.dart';

/// Service untuk operasi koleksi Firestore: `users`
class UserService {
  final FirebaseFirestore? _firestore;

  UserService({FirebaseFirestore? firestore})
      : _firestore = firestore ??
            (Firebase.apps.isNotEmpty ? FirebaseFirestore.instance : null);

  CollectionReference<Map<String, dynamic>>? get _usersRef =>
      _firestore?.collection(FirebaseConfig.usersCollection);

  /// Ambil data profil user berdasarkan UID
  Future<UserModel?> getUser(String uid) async {
    if (_usersRef == null) return null;
    try {
      final doc = await _usersRef!.doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    } catch (e) {
      return null;
    }
  }

  /// Stream data profil user secara realtime
  Stream<UserModel?> getUserStream(String uid) {
    if (_usersRef == null) return Stream.value(null);
    return _usersRef!.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  /// Buat dokumen user baru (dipanggil saat registrasi)
  Future<void> createUser(UserModel user) async {
    if (_usersRef == null) return;
    try {
      await _usersRef!.doc(user.uid).set(user.toFirestore());
    } catch (e) {
      rethrow;
    }
  }

  /// Update data profil user (nama, telepon, alamat)
  Future<void> updateProfile({
    required String uid,
    String? namaLengkap,
    String? noTelepon,
    String? alamat,
    String? fotoUrl,
  }) async {
    if (_usersRef == null) return;
    try {
      final Map<String, dynamic> updates = {
        'updated_at': FieldValue.serverTimestamp(),
      };

      if (namaLengkap != null) updates['nama_lengkap'] = namaLengkap.trim();
      if (noTelepon != null) updates['no_telepon'] = noTelepon.trim();
      if (alamat != null) updates['alamat'] = alamat.trim();
      if (fotoUrl != null) updates['foto_url'] = fotoUrl;

      await _usersRef!.doc(uid).update(updates);
    } catch (e) {
      rethrow;
    }
  }

  /// Cek apakah user memiliki peran admin
  Future<bool> checkIsAdmin(String uid) async {
    try {
      final user = await getUser(uid);
      return user?.role == UserRole.admin;
    } catch (e) {
      return false;
    }
  }

  /// Perbarui peran user (Pelanggan / Admin)
  Future<void> updateUserRole(String uid, UserRole role) async {
    if (_usersRef == null) return;
    try {
      await _usersRef!.doc(uid).update({
        'role': role.value,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Ambil daftar semua user (khusus Admin)
  Future<List<UserModel>> getAllUsers() async {
    if (_usersRef == null) return [];
    try {
      final snapshot = await _usersRef!.orderBy('created_at', descending: true).get();
      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    } catch (e) {
      return [];
    }
  }
}
