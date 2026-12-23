import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../../transactions/data/transaction_models.dart';

class PendingSharePayload {
  const PendingSharePayload({
    required this.imagePath,
    required this.source,
    required this.id,
  });

  final String imagePath;
  final TransactionSource source;
  final int id;
}

class PendingShareNotifier extends Notifier<PendingSharePayload?> {
  StreamSubscription<List<SharedMediaFile>>? _mediaSub;
  int _seq = 0;

  @override
  PendingSharePayload? build() {
    _mediaSub?.cancel();
    _initShareListener();
    ref.onDispose(() => _mediaSub?.cancel());
    return null;
  }

  Future<void> _initShareListener() async {
    try {
      _mediaSub = ReceiveSharingIntent.instance.getMediaStream().listen(
        _handleSharedFiles,
        onError: (_) {},
      );
      final initial = await ReceiveSharingIntent.instance.getInitialMedia();
      if (initial.isNotEmpty) {
        _handleSharedFiles(initial);
        await ReceiveSharingIntent.instance.reset();
      }
    } catch (_) {
      // Plugin channel is unavailable in non-mobile/test environments.
    }
  }

  void _handleSharedFiles(List<SharedMediaFile> files) {
    for (final file in files) {
      if (file.type == SharedMediaType.image && file.path.isNotEmpty) {
        state = PendingSharePayload(
          imagePath: file.path,
          source: TransactionSource.share,
          id: ++_seq,
        );
        return;
      }
    }
  }

  void enqueueFromCameraOrGallery(String imagePath) {
    state = PendingSharePayload(
      imagePath: imagePath,
      source: TransactionSource.camera,
      id: ++_seq,
    );
  }

  void clear() {
    state = null;
  }
}

final pendingShareProvider =
    NotifierProvider<PendingShareNotifier, PendingSharePayload?>(
  PendingShareNotifier.new,
);
