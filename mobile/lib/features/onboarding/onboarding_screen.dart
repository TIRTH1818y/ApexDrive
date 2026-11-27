// lib/features/onboarding/onboarding_screen.dart
// Interactive 5-step first-time user guide explaining ApexDrive Universal Gamepad.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../theme/app_theme.dart';

class _OnboardingStep {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color accent;
  final List<String> highlights;

  const _OnboardingStep({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.accent,
    required this.highlights,
  });
}

class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isReplay;
  const OnboardingScreen({super.key, this.isReplay = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageCtrl = PageController();
  int _pageIndex = 0;

  static const List<_OnboardingStep> _steps = [
    _OnboardingStep(
      title: 'Connect Phone to PC',
      subtitle: 'Step 1 • Fast Wireless PC Link',
      description:
          'Start ApexDrive Windows Hub on your PC (with ViGEmBus driver installed), then connect both devices to the same Wi-Fi.',
      icon: Icons.qr_code_scanner_rounded,
      accent: Color(0xFF4F8BFF),
      highlights: [
        'Run start_hub.bat / Windows Hub on your PC',
        'Tap Scan QR on the Home screen or enter your PC IP',
        'Connection pill shows Connected when your PC is ready',
      ],
    ),
    _OnboardingStep(
      title: 'Choose a Default Controller',
      subtitle: 'Step 2 • Ready-to-Use Setups',
      description:
          'Tap any Default Controller card on the Home screen to launch straight into landscape gameplay.',
      icon: Icons.sports_esports_rounded,
      accent: Color(0xFF10B981),
      highlights: [
        'Classic Gamepad: Dual sticks, triggers & ABXY (GTA V / Action)',
        'Racing Controller: Wheel, pedals & gears (F1 / Forza)',
        'FPS Controller: Fast look/move sticks, Aim (LT) & Fire (RT)',
      ],
    ),
    _OnboardingStep(
      title: 'Create a Custom Controller',
      subtitle: 'Step 3 • Build Your Own Layout',
      description:
          'Tap + Create Controller to build a custom layout from a Blank Canvas or copy any Default template.',
      icon: Icons.add_box_rounded,
      accent: Color(0xFF22D3EE),
      highlights: [
        'Name your layout & choose Blank or Default Template',
        'Default controllers stay protected and are never overwritten',
        'Custom layouts are saved cleanly under My Custom Controllers',
      ],
    ),
    _OnboardingStep(
      title: 'Add and Arrange Buttons',
      subtitle: 'Step 4 • Visual Top-Toolbar Editor',
      description:
          'Use the compact top toolbar and Visual Button Library while keeping your whole controller canvas visible.',
      icon: Icons.touch_app_rounded,
      accent: Color(0xFFF59E0B),
      highlights: [
        'Tap Add Control to browse real button previews',
        'Drag buttons anywhere on screen to reposition them',
        'Use corner handles or Resize tool to scale any control',
      ],
    ),
    _OnboardingStep(
      title: 'Map Controls',
      subtitle: 'Step 5 • Custom Actions for Any Game',
      description:
          'Select any button and tap Mapping in the top toolbar to assign Xbox, PlayStation, Racing, or FPS actions.',
      icon: Icons.tune_rounded,
      accent: Color(0xFF8B5CF6),
      highlights: [
        'Map triggers, sticks, bumpers, ABXY & special game keys',
        'Adjust sensitivity, dead zone & curve inside Advanced',
        'Undo, Redo, or Reset anytime while designing',
      ],
    ),
    _OnboardingStep(
      title: 'Save & Start Playing',
      subtitle: 'Step 6 • Instant Landscape Play',
      description:
          'Tap Save (or Save & Play). ApexDrive rotates into landscape automatically and restores your screen on exit.',
      icon: Icons.play_circle_fill_rounded,
      accent: Color(0xFF10B981),
      highlights: [
        'Your custom controllers stay saved after restarting the app',
        'Tap any saved card anytime to jump right into gameplay',
        'Revisit this tutorial anytime in Settings → Help',
      ],
    ),
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _complete() {
    final settings = ref.read(settingsProvider);
    if (!settings.hasCompletedOnboarding) {
      ref
          .read(settingsProvider.notifier)
          .update(settings.copyWith(hasCompletedOnboarding: true));
    }
    if (!mounted) return;
    if (widget.isReplay && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/home');
    }
  }

  void _next() {
    if (_pageIndex < _steps.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _complete();
    }
  }

  void _back() {
    if (_pageIndex > 0) {
      _pageCtrl.previousPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _pageIndex == _steps.length - 1;
    final paletteColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with step counter and Skip button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Text(
                      'STEP ${_pageIndex + 1} OF ${_steps.length}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _complete,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.textSecondary,
                    ),
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),

            // Paged Cards
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: _steps.length,
                onPageChanged: (idx) => setState(() => _pageIndex = idx),
                itemBuilder: (ctx, idx) => _StepView(step: _steps[idx]),
              ),
            ),

            // Bottom Navigation & Progress Dots
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_steps.length, (idx) {
                      final active = idx == _pageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 7,
                        width: active ? 24 : 7,
                        decoration: BoxDecoration(
                          color: active ? paletteColor : AppTheme.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (_pageIndex > 0) ...[
                        Expanded(
                          flex: 1,
                          child: OutlinedButton(
                            onPressed: _back,
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: _next,
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                isLast ? AppTheme.success : paletteColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isLast ? 'Get Started' : 'Next',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                isLast
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepView extends StatelessWidget {
  final _OnboardingStep step;
  const _StepView({required this.step});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactHeight = constraints.maxHeight < 420;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - 16,
              maxWidth: 560,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Clean Illustration Card
                Container(
                  width: isCompactHeight ? 88 : 116,
                  height: isCompactHeight ? 88 : 116,
                  decoration: BoxDecoration(
                    color: step.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: step.accent.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    step.icon,
                    size: isCompactHeight ? 44 : 58,
                    color: step.accent,
                  ),
                ),
                SizedBox(height: isCompactHeight ? 16 : 26),

                // Subtitle pill
                Text(
                  step.subtitle.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: step.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 8),

                // Title
                Text(
                  step.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: isCompactHeight ? 22 : 26,
                        color: AppTheme.textPrimary,
                      ),
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  step.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),

                // Key Highlights List
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    children: step.highlights.map((h) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                              color: step.accent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                h,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
