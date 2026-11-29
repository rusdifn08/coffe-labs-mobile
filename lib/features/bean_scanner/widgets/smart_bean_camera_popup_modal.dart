import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/router/app_router.dart';
import '../../../screens/brew_timer_screen.dart';
import '../../auth/utils/auth_navigation_helper.dart';
import '../../../services/trial_service.dart';
import '../../in_app_trainer/presentation/in_app_bean_trainer_screen.dart';
import '../controllers/bean_scanner_controller.dart';
import '../controllers/selected_brew_bean_controller.dart';
import '../models/bean_scan_state.dart';
import '../models/resolved_coffee_bean.dart';
import 'scanned_bag_bounding_box_overlay.dart';

class SmartBeanCameraPopupModal extends ConsumerStatefulWidget {
  final ValueChanged<ResolvedCoffeeBean>? onBeanSelected;
  final String? selectButtonLabel;

  const SmartBeanCameraPopupModal({
    super.key,
    this.onBeanSelected,
    this.selectButtonLabel,
  });

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: false,
      builder: (ctx) => const SmartBeanCameraPopupModal(),
    );
  }

  /// Opens the smart OCR bag scanner in picker mode and resolves with the detected bean.
  static Future<ResolvedCoffeeBean?> scanForBean(
    BuildContext context, {
    String selectButtonLabel = 'Gunakan Biji Ini untuk Live Brew',
  }) {
    return showModalBottomSheet<ResolvedCoffeeBean>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: false,
      builder: (ctx) => SmartBeanCameraPopupModal(
        selectButtonLabel: selectButtonLabel,
        onBeanSelected: (bean) => Navigator.of(ctx).pop(bean),
      ),
    );
  }

  @override
  ConsumerState<SmartBeanCameraPopupModal> createState() => _SmartBeanCameraPopupModalState();
}

class _SmartBeanCameraPopupModalState extends ConsumerState<SmartBeanCameraPopupModal> {
  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isFlashOn = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.onBeanSelected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(beanScannerControllerProvider.notifier).reset();
        }
      });
    }
    _initCamera();
  }

  Future<void> _initCamera() async {
    // Di Desktop (Windows/macOS/Linux) atau Web, plugin kamera live preview tidak tersedia.
    // Menghindari MissingPluginException dengan memeriksa platform terlebih dahulu.
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        final backCam = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        _cameraController = CameraController(
          backCam,
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() => _isCameraReady = true);
        }
      }
    } catch (e) {
      debugPrint('Camera init platform fallback: $e');
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    try {
      final next = !_isFlashOn;
      await _cameraController!.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      setState(() => _isFlashOn = next);
    } catch (_) {}
  }

  Future<void> _takePhoto() async {
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final xfile = await _cameraController!.takePicture();
        final file = File(xfile.path);
        ref.read(beanScannerControllerProvider.notifier).processImage(file);
        return;
      } catch (e) {
        debugPrint('Camera take picture error: $e');
      }
    }

    // Fallback: ImagePicker camera
    final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 92);
    if (picked != null) {
      ref.read(beanScannerControllerProvider.notifier).processImage(File(picked.path));
    }
  }

  Future<void> _pickFromGallery() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (picked != null) {
      ref.read(beanScannerControllerProvider.notifier).processImage(File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(beanScannerControllerProvider);
    final size = MediaQuery.of(context).size;

    return Container(
      height: size.height * 0.88,
      decoration: const BoxDecoration(
        color: Color(0xFF141210), // Deep Espresso Dark Background
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Color(0xFF5C3A21), width: 1.5)),
      ),
      child: Column(
        children: [
          // Drag Handle & Header Bar
          _buildHeaderBar(),

          // Body Switcher based on State
          Expanded(
            child: switch (state) {
              BeanScanStateIdle() => _buildViewfinderView(),
              BeanScanStateCapturing() => _buildScanningAnimationView(null),
              BeanScanStateAnalyzing(:final imageFile) => _buildScanningAnimationView(imageFile),
              BeanScanStateResolved(:final bean, :final imageFile) => _buildResultView(bean, imageFile),
              BeanScanStateError(:final message) => _buildErrorView(message),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFF5C3A21).withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.center_focus_strong_rounded, color: Color(0xFFD4AF37), size: 18),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart Coffee Bag Scanner',
                  style: TextStyle(color: Color(0xFFF9F5EE), fontSize: 15, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Deteksi kemasan, varietas, proses & resep V60',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () {
              Navigator.pop(context);
              context.push(AppRoutes.inAppTrainer);
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFD4AF37).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.5), width: 1),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, color: Color(0xFFD4AF37), size: 13),
                  SizedBox(width: 4),
                  Text(
                    'Latih AI',
                    style: TextStyle(
                      color: Color(0xFFD4AF37),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(CupertinoIcons.xmark_circle_fill, color: Colors.white38),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildViewfinderView() {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Camera preview or aesthetic placeholder
                  if (_isCameraReady && _cameraController != null)
                    CameraPreview(_cameraController!)
                  else
                    Container(
                      color: const Color(0xFF1E1A17),
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD4AF37).withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.3)),
                              ),
                              child: const Icon(Icons.photo_library_outlined, size: 40, color: Color(0xFFD4AF37)),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              (!kIsWeb && (Platform.isAndroid || Platform.isIOS))
                                  ? 'Arahkan kamera ke kemasan kopi'
                                  : 'Mode Unggah Galeri Aktif',
                              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              (!kIsWeb && (Platform.isAndroid || Platform.isIOS))
                                  ? 'Posisikan bungkusan kopi di tengah bingkai'
                                  : 'Pilih foto kemasan kopi dari galeri komputer Anda untuk dipindai oleh AI Vision',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                            if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) ...[
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _pickFromGallery,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF5C3A21),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                ),
                                icon: const Icon(Icons.folder_open_rounded, size: 18),
                                label: const Text('Pilih dari Galeri', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                  // Overlay Guideline Corners
                  _buildPackagingGuideOverlay(),
                ],
              ),
            ),
          ),
        ),

        // Controls bar (Flash, Shutter, Gallery)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
          decoration: const BoxDecoration(
            color: Color(0xFF191613),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Flash Button
              IconButton(
                icon: Icon(
                  _isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                  color: _isFlashOn ? const Color(0xFFD4AF37) : Colors.white70,
                  size: 26,
                ),
                onPressed: _toggleFlash,
              ),

              // Tactile Shutter Button
              GestureDetector(
                onTap: _takePhoto,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF5C3A21),
                    border: Border.all(color: const Color(0xFFF9F5EE), width: 3.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF5C3A21).withValues(alpha: 0.5),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFD4AF37),
                      ),
                      child: const Icon(Icons.camera_alt, color: Colors.black, size: 28),
                    ),
                  ),
                ),
              ),

              // Gallery Button
              IconButton(
                icon: const Icon(Icons.photo_library_outlined, color: Colors.white70, size: 26),
                onPressed: _pickFromGallery,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPackagingGuideOverlay() {
    return Stack(
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.4), width: 1.2),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        // Corner Accent Bracket Animation
        Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            child: CustomPaint(
              painter: _CornerBracketPainter(color: const Color(0xFFD4AF37)),
              child: const SizedBox.expand(),
            ),
          ),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(begin: const Offset(0.98, 0.98), end: const Offset(1.02, 1.02), duration: 1500.ms),
        Positioned(
          bottom: 44,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: const Text(
                'Posisikan kemasan kopi di dalam bingkai',
                style: TextStyle(color: Color(0xFFF9F5EE), fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScanningAnimationView(File? imageFile) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (imageFile != null && imageFile.existsSync())
          Image.file(imageFile, fit: BoxFit.cover)
        else
          Container(color: const Color(0xFF1E1A17)),

        Container(color: Colors.black.withValues(alpha: 0.55)),

        // Laser scan sweep line
        Column(
          children: [
            Container(
              height: 3,
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(color: const Color(0xFFD4AF37).withValues(alpha: 0.8), blurRadius: 16, spreadRadius: 4),
                ],
                gradient: const LinearGradient(
                  colors: [Colors.transparent, Color(0xFFD4AF37), Colors.transparent],
                ),
              ),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveY(begin: 40, end: 400, duration: 1400.ms, curve: Curves.easeInOut),
          ],
        ),

        // Floating recognition steps
        Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.symmetric(horizontal: 36),
            decoration: BoxDecoration(
              color: const Color(0xFF141210).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF5C3A21), width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CupertinoActivityIndicator(color: Color(0xFFD4AF37), radius: 14),
                const SizedBox(height: 16),
                const Text(
                  'Menganalisis Kemasan Kopi...',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  '1. On-device Object Detection\n2. Spatial OCR & Text Hierarchy\n3. Trigram Fuzzy & Lexicon Matching',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11.5, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultView(ResolvedCoffeeBean bean, File imageFile) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Interactive Visual Bounding-Box Plotting Overlay
          ScannedBagBoundingBoxOverlay(
            imageFile: imageFile,
            blocks: bean.classifiedBlocks,
            height: 230,
          ),
          const SizedBox(height: 14),

          // 2. Top Summary Banner with Verification & Sommelier Badges
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1916),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF5C3A21), width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: bean.notesSource == 'ON_DEVICE_AI_FEW_SHOT_MODEL'
                                ? const Color(0xFF00B0FF).withValues(alpha: 0.25)
                                : (bean.isCatalogVerified
                                    ? const Color(0xFF1B5E20).withValues(alpha: 0.35)
                                    : const Color(0xFFD4AF37).withValues(alpha: 0.2)),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: bean.notesSource == 'ON_DEVICE_AI_FEW_SHOT_MODEL'
                                  ? const Color(0xFF00E5FF)
                                  : (bean.isCatalogVerified ? Colors.greenAccent : const Color(0xFFD4AF37)),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            bean.notesSource.startsWith('🎯')
                                ? bean.notesSource
                                : (bean.notesSource == 'ON_DEVICE_AI_FEW_SHOT_MODEL'
                                    ? '🎯 Trained AI Model Match (${bean.confidenceScore.toStringAsFixed(0)}%)'
                                    : (bean.isCatalogVerified || bean.notesSource == 'CATALOG_VERIFIED'
                                        ? '✓ Katalog Terverifikasi'
                                        : (bean.notesSource == 'AI_SOMMELIER_INFERRED'
                                            ? '✨ Cognitive AI Sommelier'
                                            : '✨ OCR Smart Extract'))),
                            style: TextStyle(
                              color: (bean.notesSource.startsWith('🎯') || bean.notesSource == 'ON_DEVICE_AI_FEW_SHOT_MODEL')
                                  ? const Color(0xFF00E5FF)
                                  : ((bean.isCatalogVerified || bean.notesSource == 'CATALOG_VERIFIED')
                                      ? Colors.greenAccent
                                      : const Color(0xFFD4AF37)),
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${bean.confidenceScore.toStringAsFixed(0)}% Match',
                          style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Text(
                        bean.notesSource.startsWith('🎯')
                            ? 'MobileNetV4 NCM'
                            : (bean.notesSource == 'ON_DEVICE_AI_FEW_SHOT_MODEL'
                                ? 'On-Device AI'
                                : (bean.isCatalogVerified ? 'Knowledge Graph' : 'Smart AI Inference')),
                        style: const TextStyle(color: Colors.white60, fontSize: 8.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  bean.fullDisplayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        bean.roasteryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Text(
                        'Roastery',
                        style: TextStyle(color: Color(0xFFD4AF37), fontSize: 8.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${bean.origin} • ${bean.altitudeMasl ?? "1500 MDPL"}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Varietas & Proses Badges
          Row(
            children: [
              Expanded(
                child: _buildParameterTile(
                  'Varietas',
                  bean.variety,
                  CupertinoIcons.leaf_arrow_circlepath,
                  isInferred: bean.isAiInferredVariety,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildParameterTile(
                  'Proses Pascapanen',
                  bean.process,
                  CupertinoIcons.drop_fill,
                  accentColor: const Color(0xFF9E2A3B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildParameterTile(
                  'Ketinggian (MDPL)',
                  bean.altitudeMasl ?? '1400 - 1800 MDPL',
                  Icons.landscape_rounded,
                  isInferred: bean.isAiInferredAltitude,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildParameterTile(
                  'Suhu Seduh Disarankan',
                  '${bean.recommendedWaterTempC}°C',
                  CupertinoIcons.thermometer,
                  accentColor: const Color(0xFFD4AF37),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Tasting Notes Chips & AI Sommelier explanation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                bean.notesSource == 'AI_SOMMELIER_INFERRED'
                    ? '✨ Tasting Notes (AI Sommelier ${bean.process}):'
                    : 'Tasting Notes (Terbaca di Kemasan):',
                style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
              Text(
                '${bean.tastingNotes.length} notes',
                style: const TextStyle(color: Colors.white38, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...bean.tastingNotes.map((note) {
                return Chip(
                  backgroundColor: const Color(0xFF26211D),
                  side: const BorderSide(color: Color(0xFF5C3A21)),
                  label: Text(note, style: const TextStyle(color: Color(0xFFF9F5EE), fontSize: 11.5)),
                  deleteIcon: const Icon(Icons.close, size: 14, color: Colors.white38),
                  onDeleted: () {
                    final updatedNotes = List<String>.from(bean.tastingNotes)..remove(note);
                    ref.read(beanScannerControllerProvider.notifier).updateResolvedBean(
                          bean.copyWith(tastingNotes: updatedNotes),
                        );
                  },
                );
              }),
              ActionChip(
                backgroundColor: const Color(0xFF1E1A17),
                side: const BorderSide(color: Color(0xFFD4AF37), width: 0.8),
                avatar: const Icon(Icons.add, size: 14, color: Color(0xFFD4AF37)),
                label: const Text(
                  '+ Tambah Note',
                  style: TextStyle(color: Color(0xFFD4AF37), fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
                onPressed: () => _showAddNoteDialog(bean),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Recommended Recipe Cards (Tap langsung masuk ke BrewTimerScreen!)
          if (bean.recommendedRecipes.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Rekomendasi Resep Presisi (Tap untuk Seduh):',
                    style: TextStyle(color: Color(0xFFD4AF37), fontSize: 11, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${bean.recommendedRecipes.length} opsi',
                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...bean.recommendedRecipes.asMap().entries.map((entry) {
              final idx = entry.key;
              final rec = entry.value;
              final isPrimary = idx == 0;
              final mins = (rec.totalTimeSeconds ~/ 60).toString();
              final secs = (rec.totalTimeSeconds % 60).toString().padLeft(2, '0');

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: isPrimary ? const Color(0xFF282018) : const Color(0xFF1E1A17),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      if (widget.onBeanSelected != null) {
                        ref.read(selectedBrewBeanProvider.notifier).setBean(bean);
                        widget.onBeanSelected!(bean);
                        return;
                      }
                      _launchBrewTimerWithRecipe(bean, rec);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isPrimary
                              ? const Color(0xFFD4AF37).withValues(alpha: 0.65)
                              : Colors.white12,
                          width: isPrimary ? 1.3 : 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD4AF37).withValues(alpha: isPrimary ? 0.22 : 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isPrimary ? '★ Utama' : 'Alternatif',
                                  style: const TextStyle(
                                    color: Color(0xFFD4AF37),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  rec.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD4AF37),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(CupertinoIcons.play_fill, color: Colors.black, size: 10),
                                    SizedBox(width: 3),
                                    Text(
                                      'Seduh',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _buildRecipeMiniChip(rec.method),
                              _buildRecipeMiniChip('${rec.coffeeGrams}g : ${rec.totalWaterGrams}ml'),
                              _buildRecipeMiniChip('${rec.suggestedTempC}°C'),
                              _buildRecipeMiniChip('$mins:$secs'),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            rec.targetNotes,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white60, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
          ],

          // Action Buttons: Foto Ulang, Mulai Seduh, & Tombol Latih AI untuk Kemasan Baru
          if (!bean.notesSource.startsWith('🎯') && bean.notesSource != 'ON_DEVICE_AI_FEW_SHOT_MODEL') ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InAppBeanTrainerScreen(
                        initialRoastery: bean.roasteryName != 'Specialty Roastery' ? bean.roasteryName : '',
                        initialBeanName: !bean.beanName.toLowerCase().startsWith('specialty coffee') ? bean.beanName : '',
                        initialProcess: bean.process,
                        initialNotes: bean.tastingNotes,
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD4AF37),
                  side: const BorderSide(color: Color(0xFFD4AF37), width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: const Color(0xFFD4AF37).withValues(alpha: 0.08),
                ),
                icon: const Icon(CupertinoIcons.sparkles, size: 16, color: Color(0xFFD4AF37)),
                label: const Text(
                  '✨ Latih AI untuk Kemasan Ini',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFFD4AF37)),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => ref.read(beanScannerControllerProvider.notifier).reset(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white24),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Foto Ulang'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (widget.onBeanSelected != null) {
                      ref.read(selectedBrewBeanProvider.notifier).setBean(bean);
                      widget.onBeanSelected!(bean);
                      return;
                    }
                    if (bean.recommendedRecipes.isNotEmpty) {
                      _launchBrewTimerWithRecipe(bean, bean.recommendedRecipes.first);
                    } else {
                      ref.read(selectedBrewBeanProvider.notifier).setBean(bean);
                      Navigator.pop(context);
                      context.push('${AppRoutes.recipes}?autoRecommend=true');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD4AF37),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: Icon(
                    widget.onBeanSelected != null
                        ? Icons.check_circle_rounded
                        : CupertinoIcons.play_fill,
                    size: 16,
                  ),
                  label: Text(
                    widget.onBeanSelected != null
                        ? (widget.selectButtonLabel ?? 'Gunakan Biji Ini')
                        : (bean.recommendedRecipes.isNotEmpty ? 'Mulai Seduh' : 'Next →'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
          if (widget.onBeanSelected == null)
            Center(
              child: TextButton.icon(
                onPressed: () {
                  ref.read(selectedBrewBeanProvider.notifier).setBean(bean);
                  Navigator.pop(context);
                  context.push('${AppRoutes.recipes}?autoRecommend=true');
                },
                icon: const Icon(Icons.menu_book_rounded, size: 14, color: Colors.white54),
                label: const Text(
                  'Atau jelajahi semua resep di World Recipes',
                  style: TextStyle(color: Colors.white54, fontSize: 11.5),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecipeMiniChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black38,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
      ),
    );
  }

  Future<void> _launchBrewTimerWithRecipe(
    ResolvedCoffeeBean bean,
    RecommendedRecipeSummary recipe,
  ) async {
    final canBrew = await TrialService.canBrew();
    if (!mounted) return;
    if (!canBrew) {
      final remaining = await TrialService.getRemainingLockDuration();
      if (!mounted) return;
      final days = remaining != null ? (remaining.inDays + 1) : 7;
      TrialService.showLockedDialog(
        context: context,
        title: 'Batas Seduh Trial Tercapai',
        message:
            'Anda telah mencapai batas 10 kali seduh pada mode trial. Fitur seduh terkunci selama 1 minggu ($days hari tersisa).\n\nSilakan login atau daftar akun resmi yang disetujui Admin untuk seduh tanpa batas!',
        onLoginTap: () => AuthNavigationHelper.openLoginScreen(context),
      );
      return;
    }

    // Simpan ke state global & suntikkan Roastery + Nama Kopi ke BrewTimerScreen
    ref.read(selectedBrewBeanProvider.notifier).setBean(bean);
    final recipeMap = recipe.toBrewTimerRecipeMap(bean);

    final nav = Navigator.of(context, rootNavigator: true);
    Navigator.of(context).pop();
    nav.push(
      MaterialPageRoute(
        builder: (_) => BrewTimerScreen(recipeData: recipeMap),
      ),
    );
  }

  void _showAddNoteDialog(ResolvedCoffeeBean bean) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1916),
        title: const Text('Tambah Tasting Note', style: TextStyle(color: Colors.white, fontSize: 14)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Contoh: Jasmine, Blueberry, Honey',
            hintStyle: TextStyle(color: Colors.white38, fontSize: 12),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD4AF37), foregroundColor: Colors.black),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                final updated = List<String>.from(bean.tastingNotes)..add(text);
                ref.read(beanScannerControllerProvider.notifier).updateResolvedBean(
                      bean.copyWith(tastingNotes: updated),
                    );
              }
              Navigator.pop(ctx);
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  Widget _buildParameterTile(String title, String value, IconData icon, {bool isInferred = false, Color? accentColor}) {
    final effectiveColor = accentColor ?? const Color(0xFFD4AF37);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1A17),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Icon(icon, color: effectiveColor, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(color: Colors.white38, fontSize: 10),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isInferred) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text(
                          '✨ AI',
                          style: TextStyle(color: Color(0xFFD4AF37), fontSize: 7.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  value,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_triangle, color: Colors.orangeAccent, size: 44),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => ref.read(beanScannerControllerProvider.notifier).reset(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5C3A21),
                foregroundColor: Colors.white,
              ),
              child: const Text('Coba Lagi'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                context.push(AppRoutes.inAppTrainer);
              },
              icon: const Icon(Icons.auto_awesome, color: Color(0xFFD4AF37), size: 16),
              label: const Text(
                'Kemasan Baru? Latih AI Studio',
                style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFD4AF37)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CornerBracketPainter extends CustomPainter {
  final Color color;

  _CornerBracketPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const arm = 26.0;

    // Top-Left
    canvas.drawLine(const Offset(0, 0), const Offset(arm, 0), paint);
    canvas.drawLine(const Offset(0, 0), const Offset(0, arm), paint);

    // Top-Right
    canvas.drawLine(Offset(size.width, 0), Offset(size.width - arm, 0), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, arm), paint);

    // Bottom-Left
    canvas.drawLine(Offset(0, size.height), Offset(arm, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(0, size.height - arm), paint);

    // Bottom-Right
    canvas.drawLine(Offset(size.width, size.height), Offset(size.width - arm, size.height), paint);
    canvas.drawLine(Offset(size.width, size.height), Offset(size.width, size.height - arm), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
