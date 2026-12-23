import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Tracks HTTP 429 `Retry-After` cooldown for auth forms.
mixin RateLimitCountdownMixin<T extends StatefulWidget> on State<T> {
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  int get cooldownSeconds => _cooldownSeconds;
  bool get isRateLimited => _cooldownSeconds > 0;

  void startCooldown(int? seconds) {
    final duration = (seconds == null || seconds <= 0) ? 30 : seconds;
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = duration);

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }
}
