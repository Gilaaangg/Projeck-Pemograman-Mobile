import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../../config/firebase_config.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_dimens.dart';
import '../../../models/enums.dart';
import '../../../models/product_model.dart';
import '../../../services/product_service.dart';
import '../../../utils/validators.dart';
import '../../../widgets/common/custom_button.dart';
import '../../../widgets/common/custom_text_field.dart';
import '../../../widgets/common/app_dialog.dart';

/// Form Tambah / Ubah Produk Panel Admin Dapur Luna
/// Mendukung upload foto dari galeri/perangkat lokal ke Firebase Storage,
/// input URL online, preview gambar langsung, dan form validasi lengkap.
class ProductFormScreen extends StatefulWidget {
  final String? productId;

  const ProductFormScreen({super.key, this.productId});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ProductService _productService = ProductService();

  final _namaController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _hargaController = TextEditingController();
  final _stokController = TextEditingController();
  final _gambarUrlController = TextEditingController();

  ProductCategory _kategori = ProductCategory.rotBasah;
  bool _aktif = true;
  bool _isLoading = false;
  bool _isInit = false;
  bool _isUploadingImage = false;

  // Byte gambar yang baru dipilih dari galeri/perangkat (kompatibel Web & Mobile)
  Uint8List? _pickedImageBytes;
  String? _pickedFileName;

  // Preset foto produk roti & kue untuk kemudahan testing / input cepat
  final List<Map<String, String>> _sampleImages = [
    {
      'label': 'Bolen Pisang',
      'url':
          'https://images.unsplash.com/photo-1608198093002-ad4e005484ec?auto=format&fit=crop&w=600&q=80',
    },
    {
      'label': 'Lapis Legit',
      'url':
          'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=600&q=80',
    },
    {
      'label': 'Nastar Klasik',
      'url':
          'https://images.unsplash.com/photo-1558961363-fa8fdf82db35?auto=format&fit=crop&w=600&q=80',
    },
    {
      'label': 'Kastengel Keju',
      'url':
          'https://images.unsplash.com/photo-1499636136210-6f4ee915583e?auto=format&fit=crop&w=600&q=80',
    },
    {
      'label': 'Roti Sobek',
      'url':
          'https://images.unsplash.com/photo-1549931319-a545dcf3bc73?auto=format&fit=crop&w=600&q=80',
    },
  ];

  @override
  void initState() {
    super.initState();
    _gambarUrlController.addListener(() {
      setState(() {});
    });

    if (widget.productId != null) {
      _loadProductData();
    }
  }

  Future<void> _loadProductData() async {
    setState(() => _isLoading = true);
    final product = await _productService.getProductById(widget.productId!);
    if (product != null) {
      _namaController.text = product.nama;
      _deskripsiController.text = product.deskripsi;
      _hargaController.text = product.harga.toString();
      _stokController.text = product.stok.toString();
      _gambarUrlController.text = product.gambarUrl ?? '';
      _kategori = product.kategori;
      _aktif = product.aktif;
    }
    setState(() {
      _isLoading = false;
      _isInit = true;
    });
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _hargaController.dispose();
    _stokController.dispose();
    _gambarUrlController.dispose();
    super.dispose();
  }

  /// Dialog pemilihan sumber foto (Web langsung buka file picker, Mobile bisa pilih Galeri/Kamera)
  Future<void> _selectImageSource() async {
    if (kIsWeb) {
      // Di Web/Browser: langsung buka file picker lokal
      await _pickAndUploadImage(source: ImageSource.gallery);
      return;
    }

    // Di Mobile (Android/iOS): tampilkan opsi Galeri atau Kamera
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppDimens.radiusXL)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppDimens.paddingL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pilih Sumber Foto Produk',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: AppDimens.fontL,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppDimens.paddingM),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.brand),
                title: const Text('Pilih dari Galeri'),
                subtitle: const Text('Ambil foto dari galeri HP'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadImage(source: ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: AppColors.brand),
                title: const Text('Ambil Foto dengan Kamera'),
                subtitle: const Text('Buka kamera dan foto produk langsung'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadImage(source: ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ambil foto dari perangkat → upload byte ke Firebase Storage → set URL
  Future<void> _pickAndUploadImage({required ImageSource source}) async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (picked == null) return; // User cancel

      final bytes = await picked.readAsBytes();

      setState(() {
        _pickedImageBytes = bytes;
        _pickedFileName = picked.name;
        _isUploadingImage = true;
      });

      if (Firebase.apps.isEmpty) {
        throw Exception('Firebase belum diinisialisasi.');
      }

      // Deteksi Content-Type
      final ext = picked.name.split('.').last.toLowerCase();
      String contentType = 'image/jpeg';
      if (ext == 'png') {
        contentType = 'image/png';
      } else if (ext == 'webp') {
        contentType = 'image/webp';
      }

      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${picked.name}';
      final storageRef = FirebaseStorage.instance
          .ref()
          .child(FirebaseConfig.productImagesPath)
          .child(fileName);

      // putData bekerja secara cross-platform di Web, Android, iOS, Windows, macOS
      final uploadTask = storageRef.putData(
        bytes,
        SettableMetadata(contentType: contentType),
      );

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      if (!mounted) return;
      setState(() {
        _gambarUrlController.text = downloadUrl;
        _isUploadingImage = false;
      });

      AppDialog.showSnackBar(
        context,
        message: 'Foto produk berhasil diunggah ke Firebase Storage!',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingImage = false);
      AppDialog.showSnackBar(
        context,
        message: 'Gagal mengunggah foto: $e',
        isError: true,
      );
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final now = DateTime.now();
      final product = ProductModel(
        id: widget.productId ?? '',
        nama: _namaController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        harga: int.parse(_hargaController.text.trim()),
        stok: int.parse(_stokController.text.trim()),
        kategori: _kategori,
        gambarUrl: _gambarUrlController.text.trim().isNotEmpty
            ? _gambarUrlController.text.trim()
            : null,
        aktif: _aktif,
        createdAt: now,
        updatedAt: now,
      );

      if (widget.productId != null) {
        await _productService.updateProduct(product);
      } else {
        await _productService.addProduct(product);
      }

      if (!mounted) return;
      AppDialog.showSnackBar(
        context,
        message: widget.productId != null
            ? 'Produk "${product.nama}" berhasil diperbarui!'
            : 'Produk "${product.nama}" berhasil ditambahkan ke katalog!',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      AppDialog.showSnackBar(
        context,
        message: 'Gagal menyimpan produk: $e',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = widget.productId != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Data Produk' : 'Tambah Produk Baru'),
      ),
      body: _isLoading && !_isInit && isEdit
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand))
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimens.paddingXXL),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ─── Nama Produk ───
                    CustomTextField(
                      controller: _namaController,
                      label: 'Nama Produk',
                      hint: 'Contoh: Bolen Pisang Keju Spesial',
                      prefixIcon: Icons.bakery_dining_outlined,
                      validator: (val) =>
                          Validators.required(val, 'Nama produk'),
                    ),
                    const SizedBox(height: AppDimens.paddingL),

                    // ─── Kategori Dropdown ───
                    const Text(
                      'Kategori Produk',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppDimens.fontM,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusL),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<ProductCategory>(
                          value: _kategori,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: ProductCategory.rotBasah,
                              child: Text(
                                  'Roti Basah (Bolen, Lapis Legit, Roti Sobek)'),
                            ),
                            DropdownMenuItem(
                              value: ProductCategory.rotiKering,
                              child: Text(
                                  'Roti Kering (Nastar, Kastengel, Putri Salju)'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _kategori = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimens.paddingL),

                    // ─── Harga & Stok ───
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: _hargaController,
                            label: 'Harga Satuan (Rp)',
                            hint: '35000',
                            prefixIcon: Icons.attach_money,
                            keyboardType: TextInputType.number,
                            validator: Validators.price,
                          ),
                        ),
                        const SizedBox(width: AppDimens.paddingM),
                        Expanded(
                          child: CustomTextField(
                            controller: _stokController,
                            label: 'Stok Toko (pcs)',
                            hint: '25',
                            prefixIcon: Icons.inventory_2_outlined,
                            keyboardType: TextInputType.number,
                            validator: Validators.stock,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimens.paddingL),

                    // ─── Foto Produk (Upload Perangkat / URL) ───
                    Container(
                      padding: const EdgeInsets.all(AppDimens.paddingL),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusXL),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.photo_library_outlined,
                                  color: AppColors.brand, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Foto Produk',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppDimens.fontM,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Area Preview dan Tombol Upload
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Kotak Preview Foto
                              GestureDetector(
                                onTap: _isUploadingImage
                                    ? null
                                    : _selectImageSource,
                                child: Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(
                                        AppDimens.radiusL),
                                    border: Border.all(
                                        color: AppColors.border, width: 1.5),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                        AppDimens.radiusL),
                                    child: _isUploadingImage
                                        ? const Center(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: AppColors.brand),
                                                SizedBox(height: 6),
                                                Text(
                                                  'Mengunggah...',
                                                  style: TextStyle(
                                                      fontSize: 10,
                                                      color: AppColors
                                                          .textSecondary),
                                                ),
                                              ],
                                            ),
                                          )
                                        : _pickedImageBytes != null
                                            ? Image.memory(
                                                _pickedImageBytes!,
                                                fit: BoxFit.cover,
                                              )
                                            : _gambarUrlController.text
                                                    .trim()
                                                    .isNotEmpty
                                                ? CachedNetworkImage(
                                                    imageUrl:
                                                        _gambarUrlController
                                                            .text
                                                            .trim(),
                                                    fit: BoxFit.cover,
                                                    placeholder: (_, __) =>
                                                        const Center(
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color:
                                                            AppColors.brand,
                                                      ),
                                                    ),
                                                    errorWidget: (_, __, ___) =>
                                                        const Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Icon(
                                                            Icons
                                                                .broken_image_outlined,
                                                            color: AppColors
                                                                .error,
                                                            size: 28),
                                                        SizedBox(height: 2),
                                                        Text(
                                                          'Gagal muat',
                                                          style: TextStyle(
                                                              color: AppColors
                                                                  .error,
                                                              fontSize: 9),
                                                        ),
                                                      ],
                                                    ),
                                                  )
                                                : const Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                          Icons
                                                              .add_photo_alternate_outlined,
                                                          size: 32,
                                                          color:
                                                              AppColors.brand),
                                                      SizedBox(height: 4),
                                                      Text(
                                                        'Pilih Foto',
                                                        style: TextStyle(
                                                            fontSize: 10,
                                                            color: AppColors
                                                                .textSecondary),
                                                      ),
                                                    ],
                                                  ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppDimens.paddingL),

                              // Tombol Upload dari Galeri/Perangkat
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: _isUploadingImage
                                          ? null
                                          : _selectImageSource,
                                      icon: _isUploadingImage
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child:
                                                  CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.drive_folder_upload,
                                              size: 20),
                                      label: Text(
                                        _isUploadingImage
                                            ? 'Mengunggah...'
                                            : (kIsWeb
                                                ? 'Pilih dari Komputer'
                                                : 'Pilih dari Galeri'),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.brand,
                                        foregroundColor: Colors.white,
                                        minimumSize:
                                            const Size(double.infinity, 44),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                              AppDimens.radiusL),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _pickedFileName != null
                                          ? 'File: $_pickedFileName'
                                          : 'Pilih file JPG, PNG, atau WEBP langsung dari perangkatmu.',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Pembatas Opsi URL
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding:
                                    EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'atau masukkan URL gambar',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Field URL Gambar
                          CustomTextField(
                            controller: _gambarUrlController,
                            label: 'URL Gambar Online',
                            hint: 'https://images.unsplash.com/...',
                            prefixIcon: Icons.link_outlined,
                            keyboardType: TextInputType.url,
                          ),
                          const SizedBox(height: 8),

                          // Quick Sample Preset Images
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                const Text(
                                  'Pilihan Contoh: ',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary),
                                ),
                                ..._sampleImages.map((sample) {
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ActionChip(
                                      label: Text(sample['label']!),
                                      labelStyle:
                                          const TextStyle(fontSize: 10),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        _gambarUrlController.text =
                                            sample['url']!;
                                        setState(() {
                                          _pickedImageBytes = null;
                                          _pickedFileName = null;
                                        });
                                      },
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimens.paddingL),

                    // ─── Deskripsi Produk ───
                    CustomTextField(
                      controller: _deskripsiController,
                      label: 'Deskripsi Produk & Rasa',
                      hint:
                          'Jelaskan rasa, tekstur, isi kemasan (misal: isi 10 pcs), dll...',
                      maxLines: 4,
                      validator: (val) =>
                          Validators.required(val, 'Deskripsi produk'),
                    ),
                    const SizedBox(height: AppDimens.paddingL),

                    // ─── Status Aktif (Soft Delete) Switch ───
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusL),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: SwitchListTile(
                        title: const Text(
                          'Tampilkan di Katalog Pelanggan',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Nonaktifkan jika produk sedang tidak diproduksi (soft delete)',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textSecondary),
                        ),
                        value: _aktif,
                        activeThumbColor: AppColors.brand,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) => setState(() => _aktif = val),
                      ),
                    ),
                    const SizedBox(height: AppDimens.paddingXXL),

                    // ─── Tombol Simpan ───
                    CustomButton(
                      text: isEdit
                          ? 'Simpan Perubahan'
                          : 'Tambah Produk ke Etalase',
                      icon: Icons.save_outlined,
                      isLoading: _isLoading,
                      onPressed: _handleSave,
                    ),
                    const SizedBox(height: AppDimens.paddingXXL),
                  ],
                ),
              ),
            ),
    );
  }
}
