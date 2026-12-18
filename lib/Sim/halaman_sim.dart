import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import '../models/sopir.dart';
import '../services/api_service.dart';
import '../service_locator.dart';
import '../theme/app_theme.dart';
import '../utils/image_processor.dart';
import '../widgets/image_detail.dart';

class SimHandoverScreen extends StatefulWidget {
  const SimHandoverScreen({super.key});

  @override
  State<SimHandoverScreen> createState() => _SimHandoverScreenState();
}

class _SimHandoverScreenState extends State<SimHandoverScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaSopirController = TextEditingController();
  final _keteranganLainController = TextEditingController();
  bool _showKeteranganLain = false;

  Set<String> _statusSim = {'Terima'};
  final List<File> _fotoBukti = [];

  List<Sopir> _daftarSopir = [];
  bool _isLoadingSopir = false;
  Sopir? _selectedSopir;

  final ImagePicker _picker = ImagePicker();
  bool _isProcessingImage = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fetchSopir();
  }

  @override
  void dispose() {
    _namaSopirController.dispose();
    _keteranganLainController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;

    String userFriendlyMessage;
    if (message.startsWith('KONEKSI_GAGAL_LOAD')) {
      userFriendlyMessage =
          'Gagal memuat daftar sopir! Periksa koneksi internet Anda.';
    } else if (message.startsWith('KONEKSI_GAGAL_SIMPAN')) {
      userFriendlyMessage =
          'Gagal menyimpan data karena masalah jaringan atau sinyal buruk. Coba lagi.';
    } else {
      userFriendlyMessage = message;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(userFriendlyMessage),
        backgroundColor: AppTheme.danger,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _fetchSopir() async {
    if (mounted) setState(() => _isLoadingSopir = true);
    try {
      final apiService = locator<ApiService>();
      final sopirList = await apiService.fetchSopir();
      if (mounted) {
        setState(() {
          _daftarSopir = sopirList;
        });
      }
    } catch (e) {
      String errorMessage = e.toString().replaceAll('Exception: ', '');
      if (e is SocketException ||
          e.toString().contains('ClientException') ||
          e.toString().contains('TimeoutException')) {
        errorMessage = 'KONEKSI_GAGAL_LOAD: $errorMessage';
      }
      if (mounted) _showError(errorMessage);
    } finally {
      if (mounted) setState(() => _isLoadingSopir = false);
    }
  }

  Future<void> _pilihSumberGambar() async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.softBlueBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_library_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Bisa pilih lebih dari satu foto'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _ambilGambar(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 6),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.softBlueBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_camera_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  title: const Text(
                    'Ambil dari Kamera',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Foto langsung dengan watermark lokasi'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _ambilGambar(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _ambilGambar(ImageSource source) async {
    List<XFile> pickedFiles = [];
    if (source == ImageSource.gallery) {
      pickedFiles = await _picker.pickMultiImage(
        maxWidth: 1920,
        imageQuality: 85,
      );
    } else {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (pickedFile != null) pickedFiles.add(pickedFile);
    }

    if (pickedFiles.isEmpty || !mounted) return;

    setState(() {
      _isProcessingImage = true;
    });

    for (XFile pickedFile in pickedFiles) {
      File? sourceFileCopy;
      try {
        final Directory tempDir = await getTemporaryDirectory();
        final String safePath =
            '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}_${pickedFile.name}';
        sourceFileCopy = await File(pickedFile.path).copy(safePath);

        final File watermarkedFile =
            await processAndWatermarkImage(XFile(sourceFileCopy.path));

        if (mounted) {
          setState(() {
            _fotoBukti.add(watermarkedFile);
          });
        }
      } catch (e) {
        if (mounted) _showError(e.toString().replaceAll('Exception: ', ''));
      } finally {
        if (sourceFileCopy != null && await sourceFileCopy.exists()) {
          try {
            await sourceFileCopy.delete();
          } catch (e) {
            debugPrint('Gagal hapus file copy: $e');
          }
        }
      }
    }

    if (mounted) setState(() => _isProcessingImage = false);
  }

  Future<void> _hapusFoto(int index) async {
    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Foto?'),
        content: const Text('Anda yakin ingin menghapus foto ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppTheme.danger),
            ),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    final File fileToDelete = _fotoBukti.removeAt(index);
    setState(() {});

    try {
      if (await fileToDelete.exists()) {
        await fileToDelete.delete();
      }
    } catch (e) {
      debugPrint('[SimForm] Gagal menghapus file dari cache: $e');
    }
  }

  void _submitForm() async {
    FocusScope.of(context).unfocus();

    final isFormValid = _formKey.currentState?.validate() ?? false;
    if (!isFormValid) {
      _showError('Mohon lengkapi semua data dengan benar.');
      return;
    }

    if (_selectedSopir == null) {
      _showError('Mohon pilih nama sopir dari daftar.');
      return;
    }

    if (_fotoBukti.isEmpty) {
      _showError('Mohon upload foto bukti.');
      return;
    }

    setState(() => _isSubmitting = true);

    final int? idSopir = int.tryParse(_selectedSopir!.id);
    if (idSopir == null || idSopir == 0) {
      _showError('ID Sopir tidak valid.');
      setState(() => _isSubmitting = false);
      return;
    }

    final String statusSimUi = _statusSim.first;
    final List<File> foto = List<File>.from(_fotoBukti);
    final String statusApi =
        statusSimUi == 'Terima' ? 'diterima' : 'diserahkan';

    try {
      final apiService = locator<ApiService>();
      await apiService.submitSimHandover(
        idSopir: idSopir,
        statusSim: statusApi,
        attachments: foto,
        keterangan:
            _showKeteranganLain ? _keteranganLainController.text : null,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data Serah SIM berhasil disimpan!'),
          backgroundColor: AppTheme.success,
        ),
      );
      Navigator.pop(context);

      for (final file in foto) {
        try {
          if (await file.exists()) {
            await file.delete();
          }
        } catch (e) {
          debugPrint('Gagal hapus file temp: $e');
        }
      }
    } catch (e) {
      if (!mounted) return;

      String errorMessage = e.toString().replaceAll('Exception: ', '');
      if (e is SocketException ||
          e.toString().contains('ClientException') ||
          e.toString().contains('TimeoutException')) {
        errorMessage = 'KONEKSI_GAGAL_SIMPAN: $errorMessage';
      }
      _showError(errorMessage);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        ),
        title: const Text('Serah SIM'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card Detail SIM
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionTitle(
                      icon: Icons.badge_rounded,
                      title: 'Detail SIM',
                      textTheme: textTheme,
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                    _buildSopirDropdown(),
                    const SizedBox(height: 20),
                    Text(
                      'Status SIM',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: const <ButtonSegment<String>>[
                          ButtonSegment<String>(
                            value: 'Terima',
                            label: Text('Terima'),
                            icon: Icon(Icons.download_rounded, size: 18),
                          ),
                          ButtonSegment<String>(
                            value: 'Serah',
                            label: Text('Serah'),
                            icon: Icon(Icons.upload_rounded, size: 18),
                          ),
                        ],
                        selected: _statusSim,
                        onSelectionChanged: (Set<String> newSelection) {
                          if (newSelection.isNotEmpty) {
                            setState(() => _statusSim = {newSelection.last});
                          }
                        },
                        style: ButtonStyle(
                          padding: WidgetStateProperty.all(
                            const EdgeInsets.symmetric(vertical: 12),
                          ),
                          backgroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? AppTheme.navy
                                : AppTheme.inputFill,
                          ),
                          foregroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? Colors.white
                                : AppTheme.navy,
                          ),
                          side: WidgetStateProperty.all(
                            const BorderSide(color: AppTheme.borderSubtle),
                          ),
                          shape: WidgetStateProperty.all(
                            RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Card Upload Foto Bukti
              _buildImagePickerList(textTheme),
              const SizedBox(height: 16),

              // Card Keterangan Lain-Lain
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: AppTheme.cardDecoration(),
                child: Column(
                  children: [
                    CheckboxListTile(
                      title: Text(
                        'Tambah Keterangan Lain-Lain',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      value: _showKeteranganLain,
                      onChanged: (bool? newValue) {
                        setState(() {
                          _showKeteranganLain = newValue ?? false;
                          if (!_showKeteranganLain) {
                            _keteranganLainController.clear();
                          }
                        });
                      },
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    if (_showKeteranganLain)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextFormField(
                          controller: _keteranganLainController,
                          decoration: const InputDecoration(
                            labelText: 'Keterangan Lain-Lain',
                            alignLabelWithHint: true,
                            prefixIcon: Icon(Icons.notes_rounded),
                          ),
                          maxLines: 3,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Submit Button
              SafeArea(
                top: false,
                left: false,
                right: false,
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: (_isSubmitting || _isProcessingImage)
                        ? null
                        : _submitForm,
                    icon: _isSubmitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.2,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      _isSubmitting ? 'MENYIMPAN...' : 'SIMPAN DATA',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
    required TextTheme textTheme,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.softBlueBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppTheme.primaryBlue),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildSopirDropdown() {
    return TypeAheadField<Sopir>(
      controller: _namaSopirController,
      decorationBuilder: (context, child) {
        return Material(
          color: Colors.white,
          type: MaterialType.card,
          elevation: 6,
          borderRadius: BorderRadius.circular(14),
          child: child,
        );
      },
      builder: (context, controller, focusNode) {
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: 'Nama Sopir',
            hintText: 'Ketik untuk mencari sopir...',
            prefixIcon: const Icon(Icons.person_search_rounded),
            suffixIcon: _isLoadingSopir
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.navy,
                      ),
                    ),
                  )
                : null,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Mohon pilih nama sopir.';
            }
            final isValid = _daftarSopir.any((s) => s.nama == value);
            if (!isValid) {
              _selectedSopir = null;
              return 'Pilih nama sopir dari daftar.';
            }
            return null;
          },
        );
      },
      suggestionsCallback: (pattern) {
        if (_isLoadingSopir) return [];
        final q = pattern.toLowerCase();
        return _daftarSopir
            .where(
              (s) =>
                  s.nama.toLowerCase().contains(q) ||
                  s.alias.toLowerCase().contains(q),
            )
            .toList();
      },
      itemBuilder: (context, sopir) => ListTile(
        dense: true,
        leading: const Icon(Icons.badge_outlined, color: AppTheme.primaryBlue),
        title: Text(
          sopir.nama,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('NIK: ${sopir.nik}'),
      ),
      onSelected: (sopir) {
        _namaSopirController.text = sopir.nama;
        _selectedSopir = sopir;
        FocusScope.of(context).unfocus();
      },
    );
  }

  Widget _buildImagePickerList(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: Icons.photo_camera_rounded,
            title: 'Upload Foto Bukti',
            textTheme: textTheme,
            trailing: _fotoBukti.isNotEmpty
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.softBlueBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_fotoBukti.length} foto',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 6),
          Text(
            'Bisa tambah lebih dari satu foto. Watermark lokasi ditambahkan otomatis.',
            style: textTheme.bodySmall?.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          if (_fotoBukti.isNotEmpty) ...[
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _fotoBukti.length,
              itemBuilder: (context, index) {
                final file = _fotoBukti[index];
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ImageDetailScreen(imageFile: file),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          file,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          cacheWidth: 300,
                        ),
                      ),
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: GestureDetector(
                        onTap: () => _hapusFoto(index),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppTheme.danger,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
          ],
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.add_a_photo_rounded, size: 20),
              label: const Text('Tambah Foto'),
              onPressed: _isProcessingImage ? null : _pilihSumberGambar,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.navy,
                backgroundColor: AppTheme.softBlueBg.withValues(alpha: 0.45),
                side: BorderSide(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.35),
                ),
              ),
            ),
          ),
          if (_isProcessingImage)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Memproses foto & watermark...',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
