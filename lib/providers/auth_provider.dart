import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/firebase_config.dart';
import '../models/enums.dart';
import '../models/user_model.dart';

/// Provider untuk autentikasi dan data user
/// Role disimpan di Firestore (bukan hanya custom claims)
class AuthProvider extends ChangeNotifier {
  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;

  User? _user;
  UserModel? _userData;
  bool _isLoading = false;
  String? _error;
  bool _isInitialized = false;

  AuthProvider({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) {
    // Guard agar widget test atau offline dev tidak crash jika Firebase belum diinisialisasi
    if (Firebase.apps.isNotEmpty) {
      _auth = auth ?? FirebaseAuth.instance;
      _firestore = firestore ?? FirebaseFirestore.instance;
      _initAuthState();
    } else {
      _isInitialized = true;
    }
  }

  // ─── Getters ───
  User? get user => _user;
  UserModel? get userData => _userData;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _userData?.isAdmin ?? false;
  bool get isPelanggan => _userData?.isPelanggan ?? true;
  String? get userDisplayName => _userData?.namaLengkap ?? _user?.displayName;
  String? get userEmail => _userData?.email ?? _user?.email;
  String? get userPhone => _userData?.noTelepon;
  String? get userAddress => _userData?.alamat;

  /// Inisialisasi state auth dari Firebase
  void _initAuthState() {
    _auth?.authStateChanges().listen((User? user) async {
      _user = user;
      if (user != null) {
        await _fetchUserData();
      } else {
        _userData = null;
      }
      _isInitialized = true;
      notifyListeners();
    });
  }

  /// Ambil data user dari Firestore
  Future<void> _fetchUserData() async {
    if (_user == null || _firestore == null) return;
    try {
      final doc = await _firestore!
          .collection(FirebaseConfig.usersCollection)
          .doc(_user!.uid)
          .get();

      if (doc.exists) {
        _userData = UserModel.fromFirestore(doc);
      }
    } catch (e) {
      debugPrint('Error fetching user data: $e');
    }
  }

  /// Refresh profil user secara eksplisit
  Future<void> refreshUser() async {
    await _fetchUserData();
    notifyListeners();
  }

  /// Login dengan email dan password
  Future<bool> login(String email, String password) async {
    if (_auth == null) {
      _setError('Layanan Firebase belum diinisialisasi');
      return false;
    }

    _setLoading(true);
    clearError();

    try {
      await _auth!.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _fetchUserData();
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_mapAuthError(e.code));
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('Terjadi kesalahan. Coba lagi ya.');
      _setLoading(false);
      return false;
    }
  }

  /// Registrasi pelanggan baru
  Future<bool> register({
    required String email,
    required String password,
    required String nama,
    required String telepon,
    String? alamat,
  }) async {
    if (_auth == null || _firestore == null) {
      _setError('Layanan Firebase belum diinisialisasi');
      return false;
    }

    _setLoading(true);
    clearError();

    try {
      final credential = await _auth!.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final now = DateTime.now();
      final newUser = UserModel(
        uid: credential.user!.uid,
        email: email.trim(),
        namaLengkap: nama.trim(),
        noTelepon: telepon.trim(),
        role: UserRole.pelanggan,
        alamat: alamat?.trim(),
        createdAt: now,
        updatedAt: now,
      );

      // Simpan di Firestore
      await _firestore!
          .collection(FirebaseConfig.usersCollection)
          .doc(credential.user!.uid)
          .set(newUser.toFirestore());

      // Update display name di Firebase Auth
      await credential.user!.updateDisplayName(nama.trim());

      _userData = newUser;
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_mapAuthError(e.code));
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('Terjadi kesalahan saat mendaftar. Coba lagi ya.');
      _setLoading(false);
      return false;
    }
  }

  /// Kirim link reset password ke email
  Future<bool> resetPassword(String email) async {
    if (_auth == null) {
      _setError('Layanan Firebase belum diinisialisasi');
      return false;
    }

    _setLoading(true);
    clearError();

    try {
      await _auth!.sendPasswordResetEmail(email: email.trim());
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_mapAuthError(e.code));
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('Gagal mengirim link reset kata sandi.');
      _setLoading(false);
      return false;
    }
  }

  /// Perbarui data profil (nama, telepon, alamat)
  Future<bool> updateProfile({
    String? namaLengkap,
    String? noTelepon,
    String? alamat,
  }) async {
    if (_user == null || _firestore == null) return false;

    _setLoading(true);
    clearError();

    try {
      final updates = <String, dynamic>{
        'updated_at': FieldValue.serverTimestamp(),
      };

      if (namaLengkap != null) updates['nama_lengkap'] = namaLengkap.trim();
      if (noTelepon != null) updates['no_telepon'] = noTelepon.trim();
      if (alamat != null) updates['alamat'] = alamat.trim();

      await _firestore!
          .collection(FirebaseConfig.usersCollection)
          .doc(_user!.uid)
          .update(updates);

      if (namaLengkap != null && namaLengkap.trim().isNotEmpty) {
        await _user!.updateDisplayName(namaLengkap.trim());
      }

      await _fetchUserData();
      _setLoading(false);
      return true;
    } catch (e) {
      _setError('Gagal memperbarui profil.');
      _setLoading(false);
      return false;
    }
  }

  /// Ubah role pengguna (berguna untuk inisialisasi akun admin & testing)
  Future<bool> setRole(UserRole role) async {
    if (_user == null || _firestore == null) return false;

    _setLoading(true);
    clearError();

    try {
      await _firestore!
          .collection(FirebaseConfig.usersCollection)
          .doc(_user!.uid)
          .update({
        'role': role.value,
        'updated_at': FieldValue.serverTimestamp(),
      });
      await _fetchUserData();
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Gagal mengubah role akun.');
      _setLoading(false);
      return false;
    }
  }

  /// Logout
  Future<void> logout() async {
    if (_auth != null) {
      await _auth!.signOut();
    }
    _userData = null;
    _user = null;
    notifyListeners();
  }

  /// Map error code Firebase Auth ke pesan yang ramah
  String _mapAuthError(String code) {
    switch (code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi tidak sesuai.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu pendek, minimal 6 karakter ya.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringanmu ya.';
      default:
        return 'Terjadi kesalahan autentikasi ($code). Coba lagi ya.';
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
