import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../application/image_compressor.dart';
import '../application/ocr_service.dart';
import '../application/pending_share_notifier.dart';
import '../data/receipt_models.dart';
import '../data/receipt_repository.dart';
import 'draft_confirm_screen.dart';

class ScanProcessingScreen extends ConsumerStatefulWidget {
  const ScanProcessingScreen({super.key});

  @override
  ConsumerState<ScanProcessingScreen> createState() =>
      _ScanProcessingScreenState();
}

class _ScanProcessingScreenState extends ConsumerState<ScanProcessingScreen> {
  final _compressor = const ImageCompressor();
  final _ocr = const MlKitOcrService();

  PendingSharePayload? _payload;
  String _stage = 'Menyiapkan gambar...';
  ApiException? _error;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _payload = ref.read(pendingShareProvider);
    Future.microtask(() {
      if (mounted) {
        ref.read(pendingShareProvider.notifier).clear();
        _runPipeline();
      }
    });
  }

  Future<void> _runPipeline() async {
    final payload = _payload;
    if (payload == null) {
      if (mounted) context.go('/home');
      return;
    }

    setState(() {
      _running = true;
      _error = null;
      _stage = 'Mengompres gambar struk...';
    });

    try {
      var compressed = await _compressor.compressFile(payload.imagePath);
      if (!mounted) return;

      setState(() => _stage = 'Membaca teks struk (OCR)...');
      final ocrText = await _ocr.extractLatinText(payload.imagePath);
      if (!mounted) return;

      setState(() => _stage = 'Menganalisis bukti transaksi...');
      final repo = ref.read(receiptRepositoryProvider);

      late final ReceiptModel receipt;
      try {
        receipt = await repo.scanReceipt(
          imageBytes: compressed.bytes,
          filename: compressed.filename,
          mimeType: compressed.mimeType,
          ocrText: ocrText,
        );
      } on ApiException catch (err) {
        if (err.code == ApiErrorCode.payloadTooLarge) {
          compressed = await _compressor.compressBytesMore(compressed.bytes);
          receipt = await repo.scanReceipt(
            imageBytes: compressed.bytes,
            filename: compressed.filename,
            mimeType: compressed.mimeType,
            ocrText: ocrText,
          );
        } else {
          rethrow;
        }
      }

      if (!mounted) return;
      context.pushReplacement(
        '/scan/confirm',
        extra: DraftConfirmArgs(
          receipt: receipt,
          imageBytes: compressed.bytes,
          source: payload.source,
        ),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = err;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = const ApiException(
          code: ApiErrorCode.unknown,
          message: 'Gagal memproses gambar struk.',
        );
      });
    }
  }

  Future<void> _retakePhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera);
    if (picked == null || !mounted) return;
    _payload = PendingSharePayload(
      imagePath: picked.path,
      source: _payload?.source ?? PendingSharePayload(imagePath: '', source: _payload!.source, id: 0).source,
      id: (_payload?.id ?? 0) + 1,
    );
    await _runPipeline();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final err = _error;
    final isUnprocessable = err?.code == ApiErrorCode.receiptUnprocessable;

    return Scaffold(
      appBar: AppBar(title: const Text('Memproses Struk')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: _running
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 20),
                        Text(
                          _stage,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 56,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isUnprocessable
                              ? 'Struk Tidak Terbaca'
                              : 'Gagal Memindai Struk',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          err?.displayMessage ?? 'Terjadi kesalahan.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (isUnprocessable) ...[
                          FilledButton(
                            onPressed: _retakePhoto,
                            child: const Text('Foto Ulang'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () =>
                                context.pushReplacement('/transactions/new'),
                            child: const Text('Isi Manual'),
                          ),
                        ] else ...[
                          FilledButton(
                            onPressed: _runPipeline,
                            child: const Text('Coba Lagi'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () =>
                                context.pushReplacement('/transactions/new'),
                            child: const Text('Isi Manual'),
                          ),
                        ],
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => context.go('/home'),
                          child: const Text('Kembali ke Beranda'),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
