/// Utility untuk validasi form input
class Validators {
  Validators._();

  /// Validasi email
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Email tidak valid';
    }
    return null;
  }

  /// Validasi password (min 6 karakter)
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (value.length < 6) {
      return 'Kata sandi minimal 6 karakter';
    }
    return null;
  }

  /// Validasi konfirmasi password
  static String? Function(String?) confirmPassword(String password) {
    return (String? value) {
      if (value == null || value.isEmpty) {
        return 'Konfirmasi kata sandi wajib diisi';
      }
      if (value != password) {
        return 'Kata sandi tidak cocok';
      }
      return null;
    };
  }

  /// Validasi nama lengkap
  static String? fullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama lengkap wajib diisi';
    }
    if (value.trim().length < 3) {
      return 'Nama minimal 3 karakter';
    }
    return null;
  }

  /// Validasi nomor telepon Indonesia
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor telepon wajib diisi';
    }
    final phoneRegex = RegExp(r'^(\+62|62|0)8[1-9][0-9]{6,10}$');
    if (!phoneRegex.hasMatch(value.trim())) {
      return 'Nomor telepon tidak valid';
    }
    return null;
  }

  /// Validasi wajib diisi
  static String? required(String? value, [String fieldName = 'Field ini']) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName wajib diisi';
    }
    return null;
  }

  /// Validasi harga (harus angka positif)
  static String? price(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Harga wajib diisi';
    }
    final price = int.tryParse(value.trim());
    if (price == null || price <= 0) {
      return 'Harga harus angka positif';
    }
    return null;
  }

  /// Validasi stok (harus angka >= 0)
  static String? stock(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Stok wajib diisi';
    }
    final stock = int.tryParse(value.trim());
    if (stock == null || stock < 0) {
      return 'Stok harus angka positif atau nol';
    }
    return null;
  }

  /// Validasi alamat pengiriman
  static String? address(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Alamat wajib diisi';
    }
    if (value.trim().length < 10) {
      return 'Alamat terlalu singkat, minimal 10 karakter';
    }
    return null;
  }
}

