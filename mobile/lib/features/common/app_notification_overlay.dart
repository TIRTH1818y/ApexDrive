// lib/features/common/app_notification_overlay.dart
// Global F1-themed HUD notification banner for all connection, pairing and telemetry alerts.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../network/ws_client.dart';
import '../../theme/app_theme.dart';

class AppNotificationOverlay extends ConsumerStatefulWidget {
  final Widget child;

  const AppNotificationOverlay({super.key, required this.child});

  @override
  ConsumerState<AppNotificationOverlay> createState() =>
      _AppNotificationOverlayState();
}

class _AppNotificationOverlayState extends ConsumerState<AppNotificationOverlay>
    with SingleTickerProviderStateMixin {
  StreamSubscription<AppNotification>? _subscription;
  AppNotification? _current;
  Timer? _dismissTimer;
  late AnimationController _anim;
  late Animation<Offset> _offsetAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _offsetAnim = Tween<Offset>(
      begin: const Offset(0.0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _fadeAnim = CurvedAnimation(parent: _anim, curve: Curves.easeOut);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _listenToNotifications();
    });
  }

  void _listenToNotifications() {
    final client = ref.read(wsClientProvider.notifier);
    _subscription = client.notificationStream.listen((n) {
      _display(n);
    });
  }

  void _display(AppNotification n) {
    _dismissTimer?.cancel();
    setState(() => _current = n);
    _anim.forward(from: 0.0);

    // Subtle tactile response for connection events
    if (n.type == NotificationType.success) {
      HapticFeedback.lightImpact();
    } else if (n.type == NotificationType.error) {
      HapticFeedback.mediumImpact();
    }

    _dismissTimer = Timer(const Duration(milliseconds: 3200), () {
      if (mounted) {
        _anim.reverse().then((_) {
          if (mounted) setState(() => _current = null);
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _dismissTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_current != null)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: SlideTransition(
              position: _offsetAnim,
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          _dismissTimer?.cancel();
                          _anim.reverse().then((_) {
                            if (mounted) setState(() => _current = null);
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10121C).withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _borderColor(_current!.type),
                              width: 1.4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.6),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                              BoxShadow(
                                color: _borderColor(_current!.type)
                                    .withValues(alpha: 0.2),
                                blurRadius: 8,
                                spreadRadius: 0.5,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: _borderColor(_current!.type)
                                      .withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _iconFor(_current!.type),
                                  color: _borderColor(_current!.type),
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _current!.title.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.2,
                                        color: _borderColor(_current!.type),
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      _current!.message,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white38,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Color _borderColor(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return const Color(0xFF00E676);
      case NotificationType.warning:
        return const Color(0xFFFFB300);
      case NotificationType.error:
        return const Color(0xFFFF3D00);
      case NotificationType.info:
        return AppTheme.cyan;
    }
  }

  IconData _iconFor(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return Icons.check_circle_rounded;
      case NotificationType.warning:
        return Icons.warning_amber_rounded;
      case NotificationType.error:
        return Icons.error_outline_rounded;
      case NotificationType.info:
        return Icons.sports_esports_rounded;
    }
  }
}
