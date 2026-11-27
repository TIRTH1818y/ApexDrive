// lib/features/home/preset_gallery_screen.dart
// Clean, beginner-friendly Home Page featuring a responsive 2-column grid
// split into Default Controllers (immutable) and My Custom Controllers,
// immediate tap-to-open landscape launch, and "+ Create Controller" wizard.

import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/game_profile.dart';
import '../../core/models/layout_model.dart';
import '../../core/providers.dart';
import '../../network/ws_client.dart';
import '../../theme/app_theme.dart';
import '../controls/widgets/control_vector_graphic.dart';
import '../qr/qr_scanner_modal.dart';

class PresetGalleryScreen extends ConsumerStatefulWidget {
  const PresetGalleryScreen({super.key});

  @override
  ConsumerState<PresetGalleryScreen> createState() =>
      _PresetGalleryScreenState();
}

class _PresetGalleryScreenState extends ConsumerState<PresetGalleryScreen>
    with WidgetsBindingObserver {
  String? _loadingControllerName;
  String? _loadingSubtitle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreNaturalOrientation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _restoreNaturalOrientation();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadingControllerName == null) {
      _restoreNaturalOrientation();
    }
  }

  void _restoreNaturalOrientation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _persistSelection(String layoutId) {
    ref.read(activeLayoutIdProvider.notifier).state = layoutId;
    final settings = ref.read(settingsProvider);
    ref
        .read(settingsProvider.notifier)
        .update(settings.copyWith(defaultLayoutId: layoutId));
  }

  Future<void> _forceLandscapeBeforeNavigate() async {
    try {
      await Future.wait([
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]),
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      ]).timeout(const Duration(milliseconds: 60));
    } catch (_) {
      // Destination screens still guard against portrait frames until rotated.
    }
  }

  Future<void> _openController(LayoutModel layout) async {
    if (_loadingControllerName != null) return;
    setState(() {
      _loadingControllerName = layout.name;
      _loadingSubtitle = 'Switching to landscape & loading controls...';
    });

    _persistSelection(layout.id);
    await _forceLandscapeBeforeNavigate();

    if (!mounted) return;
    final route = '/drive?layoutId=${Uri.encodeComponent(layout.id)}';
    setState(() {
      _loadingControllerName = null;
      _loadingSubtitle = null;
    });
    context.go(route);
  }

  Future<void> _openEditorForLayout(LayoutModel layout) async {
    if (_loadingControllerName != null) return;

    // Default layouts must never be overwritten: fork into a separate custom copy.
    LayoutModel target = layout;
    if (layout.isBuiltInDefault) {
      target = ref.read(layoutStoreProvider.notifier).createCustomLayout(
            name: '${layout.name} Custom',
            templateId: layout.id,
          );
    }

    setState(() {
      _loadingControllerName = target.name;
      _loadingSubtitle = 'Switching to landscape editor...';
    });

    _persistSelection(target.id);
    await _forceLandscapeBeforeNavigate();

    if (!mounted) return;
    final route = '/editor?layoutId=${Uri.encodeComponent(target.id)}';
    setState(() {
      _loadingControllerName = null;
      _loadingSubtitle = null;
    });
    context.go(route);
  }

  Future<void> _showCreateControllerDialog() async {
    final layouts = ref.read(layoutStoreProvider);
    final defaults = [
      layouts['classic_gamepad'] ?? LayoutModel.classicGamepad(),
      layouts['racing_controller'] ?? LayoutModel.racingController(),
      layouts['fps_controller'] ?? LayoutModel.fpsController(),
    ];

    final nameCtrl = TextEditingController();
    bool startFromTemplate = true;
    String selectedTemplateId = 'classic_gamepad';
    String? nameError;

    final result = await showDialog<Map<String, String?>>(
      context: context,
      builder: (ctx) {
        final accent = Theme.of(ctx).colorScheme.primary;
        return StatefulBuilder(
          builder: (ctx, setModalState) => AlertDialog(
            backgroundColor: AppTheme.surfaceCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppTheme.border),
            ),
            title: Row(
              children: [
                Icon(Icons.add_circle_outline_rounded, color: accent, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Create Custom Controller',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Controller Name',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameCtrl,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: 'e.g. GTA V Driving, CoD Custom',
                        errorText: nameError,
                        isDense: true,
                      ),
                      onChanged: (_) {
                        if (nameError != null) {
                          setModalState(() => nameError = null);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Starting Option',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _StartOptionTile(
                            title: 'Blank Layout',
                            subtitle: 'Empty canvas',
                            icon: Icons.crop_free_rounded,
                            selected: !startFromTemplate,
                            accent: accent,
                            onTap: () =>
                                setModalState(() => startFromTemplate = false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _StartOptionTile(
                            title: 'Default Template',
                            subtitle: 'Start pre-built',
                            icon: Icons.dashboard_customize_outlined,
                            selected: startFromTemplate,
                            accent: accent,
                            onTap: () =>
                                setModalState(() => startFromTemplate = true),
                          ),
                        ),
                      ],
                    ),
                    if (startFromTemplate) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Choose Template',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: defaults.map((t) {
                          final active = selectedTemplateId == t.id;
                          return ChoiceChip(
                            label: Text(
                              t.name,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: active
                                    ? Colors.white
                                    : AppTheme.textSecondary,
                              ),
                            ),
                            selected: active,
                            selectedColor: accent,
                            backgroundColor: AppTheme.surface,
                            side: BorderSide(
                              color: active ? accent : AppTheme.border,
                            ),
                            onSelected: (_) =>
                                setModalState(() => selectedTemplateId = t.id),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton.icon(
                onPressed: () {
                  final trimmed = nameCtrl.text.trim();
                  if (trimmed.isEmpty) {
                    setModalState(
                        () => nameError = 'Please enter a controller name');
                    return;
                  }
                  Navigator.pop(ctx, {
                    'name': trimmed,
                    'templateId': startFromTemplate ? selectedTemplateId : null,
                  });
                },
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: const Text('Create & Edit'),
              ),
            ],
          ),
        );
      },
    );

    if (result == null || !mounted) return;

    final created = ref.read(layoutStoreProvider.notifier).createCustomLayout(
          name: result['name'] ?? 'My Controller',
          templateId: result['templateId'],
        );

    await _openEditorForLayout(created);
  }

  Future<void> _showRenameDialog(LayoutModel layout) async {
    final ctrl = TextEditingController(text: layout.name);
    String? error;
    final renamed = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppTheme.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppTheme.border),
          ),
          title: const Text(
            'Rename Controller',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 16),
          ),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Controller name',
              errorText: error,
              isDense: true,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = ctrl.text.trim();
                if (trimmed.isEmpty) {
                  setModalState(() => error = 'Name cannot be empty');
                  return;
                }
                Navigator.pop(ctx, trimmed);
              },
              child: const Text('Save Name'),
            ),
          ],
        ),
      ),
    );
    if (renamed != null && mounted) {
      ref.read(layoutStoreProvider.notifier).renameLayout(layout.id, renamed);
    }
  }

  Future<void> _confirmDeleteLayout(LayoutModel layout) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: const Text(
          'Delete Custom Controller?',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 16),
        ),
        content: Text(
          'Remove "${layout.name}" from My Custom Controllers? This cannot be undone.',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ref.read(layoutStoreProvider.notifier).deleteLayout(layout.id);
      if (ref.read(activeLayoutIdProvider) == layout.id) {
        _persistSelection('classic_gamepad');
      }
    }
  }

  void _showGameProfileSheet(BuildContext context, String currentProfileId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppTheme.border),
      ),
      builder: (ctx) {
        final accent = Theme.of(ctx).colorScheme.primary;
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    Icon(Icons.gamepad_rounded, color: accent, size: 22),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Game Profiles & Compatibility',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Pick a PC game category for guidance',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textMuted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppTheme.border),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  itemCount: GameProfile.presets.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final p = GameProfile.presets[idx];
                    final selected = p.id == currentProfileId;
                    return InkWell(
                      onTap: () {
                        final settings = ref.read(settingsProvider);
                        ref.read(settingsProvider.notifier).update(
                              settings.copyWith(activeGameProfileId: p.id),
                            );
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.withValues(alpha: 0.12)
                              : AppTheme.surfaceCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? accent : AppTheme.border,
                            width: selected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(p.icon,
                                    color: selected
                                        ? accent
                                        : AppTheme.textSecondary,
                                    size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    p.name,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surface,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: AppTheme.border),
                                  ),
                                  child: Text(
                                    p.categoryLabel,
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              p.examples,
                              style: TextStyle(
                                color: accent,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              p.compatibilityNote,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11.5,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final layouts = ref.watch(layoutStoreProvider);
    final connState = ref.watch(wsClientProvider);
    final settings = ref.watch(settingsProvider);
    final profile = GameProfile.byId(settings.activeGameProfileId);

    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final accent = Theme.of(context).colorScheme.primary;

    // 1. Default Controllers (strictly built-in, never overwritten)
    final defaultControllers = [
      layouts['classic_gamepad'] ?? LayoutModel.classicGamepad(),
      layouts['racing_controller'] ?? LayoutModel.racingController(),
      layouts['fps_controller'] ?? LayoutModel.fpsController(),
    ];

    // 2. User-created & customized saved controllers
    final customControllers = layouts.values
        .where(LayoutStoreNotifier.isUserCustomLayout)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final crossAxisCount = screenWidth >= 920 ? 3 : 2;
    final cardExtent = screenWidth < 360 ? 196.0 : 210.0;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            backgroundColor: AppTheme.surface,
            elevation: 0,
            titleSpacing: 14,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: accent.withValues(alpha: 0.45)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/icons/app_icon.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                        Icons.sports_esports_rounded,
                        color: accent,
                        size: 18),
                  ),
                ),
                const SizedBox(width: 10),
                const Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ApexDrive',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                          letterSpacing: 0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Universal PC Controller',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.help_outline_rounded,
                    color: AppTheme.textSecondary),
                tooltip: 'Tutorial & Help',
                onPressed: () => context.push('/onboarding?replay=1'),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined,
                    color: AppTheme.textPrimary),
                tooltip: 'Settings',
                onPressed: () => context.go('/settings'),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // ── Slim Connection & Compatibility Strip ──────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ConnectionBar(
                          connState: connState,
                          pcAddress: settings.pcAddress,
                          port: settings.port,
                          onConnect: () => ref
                              .read(wsClientProvider.notifier)
                              .connect(settings),
                          onDisconnect: () =>
                              ref.read(wsClientProvider.notifier).disconnect(),
                          onScanQr: () => QrScannerModal.show(context),
                          onOpenConnectionSettings: () =>
                              context.go('/settings?tab=1'),
                        ),
                        const SizedBox(height: 8),
                        _GameProfileBar(
                          profile: profile,
                          onTap: () => _showGameProfileSheet(
                              context, settings.activeGameProfileId),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Section 1: Default Controllers ─────────────────────────
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(14, 16, 14, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Default Controllers',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'Tap any card to play',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: cardExtent,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (ctx, idx) {
                        final layout = defaultControllers[idx];
                        return _ControllerGridCard(
                          layout: layout,
                          isDefault: true,
                          accent: accent,
                          description: _descriptionForDefault(layout),
                          onTap: () => _openController(layout),
                          menuBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'play',
                              child: Row(
                                children: [
                                  Icon(Icons.play_arrow_rounded, size: 18),
                                  SizedBox(width: 8),
                                  Text('Open Controller'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'customize',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined, size: 17),
                                  SizedBox(width: 8),
                                  Text('Customize Custom Copy'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'duplicate',
                              child: Row(
                                children: [
                                  Icon(Icons.copy_outlined, size: 17),
                                  SizedBox(width: 8),
                                  Text('Duplicate to Custom'),
                                ],
                              ),
                            ),
                          ],
                          onMenuAction: (action) {
                            if (action == 'play') {
                              _openController(layout);
                            } else if (action == 'customize') {
                              _openEditorForLayout(layout);
                            } else if (action == 'duplicate') {
                              ref
                                  .read(layoutStoreProvider.notifier)
                                  .duplicateLayout(layout.id);
                            }
                          },
                        );
                      },
                      childCount: defaultControllers.length,
                    ),
                  ),
                ),

                // ── Section 2: My Custom Controllers ───────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 22, 12, 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'My Custom Controllers',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _showCreateControllerDialog,
                          style: TextButton.styleFrom(
                            foregroundColor: accent,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: const Text(
                            'Create',
                            style: TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (customControllers.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
                    sliver: SliverToBoxAdapter(
                      child: _EmptyCustomControllersCard(
                        accent: accent,
                        onCreate: _showCreateControllerDialog,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        mainAxisExtent: cardExtent,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (ctx, idx) {
                          if (idx == 0) {
                            return _CreateControllerGridCard(
                              accent: accent,
                              onTap: _showCreateControllerDialog,
                            );
                          }
                          final custom = customControllers[idx - 1];
                          return _ControllerGridCard(
                            layout: custom,
                            isDefault: false,
                            accent: accent,
                            description: custom.description?.isNotEmpty == true
                                ? custom.description!
                                : '${custom.controls.length} customizable controls',
                            onTap: () => _openController(custom),
                            menuBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'play',
                                child: Row(
                                  children: [
                                    Icon(Icons.play_arrow_rounded, size: 18),
                                    SizedBox(width: 8),
                                    Text('Open Controller'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 17),
                                    SizedBox(width: 8),
                                    Text('Edit Controls'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'rename',
                                child: Row(
                                  children: [
                                    Icon(Icons.drive_file_rename_outline,
                                        size: 17),
                                    SizedBox(width: 8),
                                    Text('Rename'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'duplicate',
                                child: Row(
                                  children: [
                                    Icon(Icons.copy_outlined, size: 17),
                                    SizedBox(width: 8),
                                    Text('Duplicate'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete_outline,
                                        size: 17, color: AppTheme.error),
                                    SizedBox(width: 8),
                                    Text('Delete',
                                        style:
                                            TextStyle(color: AppTheme.error)),
                                  ],
                                ),
                              ),
                            ],
                            onMenuAction: (action) {
                              switch (action) {
                                case 'play':
                                  _openController(custom);
                                case 'edit':
                                  _openEditorForLayout(custom);
                                case 'rename':
                                  _showRenameDialog(custom);
                                case 'duplicate':
                                  ref
                                      .read(layoutStoreProvider.notifier)
                                      .duplicateLayout(custom.id);
                                case 'delete':
                                  _confirmDeleteLayout(custom);
                              }
                            },
                          );
                        },
                        childCount: customControllers.length + 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // ── Full-screen Loading Transition Overlay ─────────────────────────
        if (_loadingControllerName != null)
          Positioned.fill(
            child: Material(
              color: AppTheme.background.withValues(alpha: 0.94),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: accent),
                      const SizedBox(height: 18),
                      Text(
                        'Opening ${_loadingControllerName!}',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _loadingSubtitle ?? 'Switching to landscape...',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _descriptionForDefault(LayoutModel layout) {
    if (layout.description != null && layout.description!.isNotEmpty) {
      return layout.description!;
    }
    switch (layout.id) {
      case 'classic_gamepad':
        return 'Dual sticks, LT/RT triggers & ABXY for PC games.';
      case 'racing_controller':
        return 'Steering wheel (or gyro), pedals & gear paddles.';
      case 'fps_controller':
        return 'Fast move/aim sticks, Aim (LT), Fire (RT) & Reload.';
      default:
        return '${layout.controls.length} controls';
    }
  }
}

// ── Connection Bar ────────────────────────────────────────────────────────────
class _ConnectionBar extends StatelessWidget {
  final WsClientState connState;
  final String pcAddress;
  final int port;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;
  final VoidCallback onScanQr;
  final VoidCallback onOpenConnectionSettings;

  const _ConnectionBar({
    required this.connState,
    required this.pcAddress,
    required this.port,
    required this.onConnect,
    required this.onDisconnect,
    required this.onScanQr,
    required this.onOpenConnectionSettings,
  });

  @override
  Widget build(BuildContext context) {
    final isConnected = connState.isConnected;
    final isBusy = connState.status == ConnectionState.connecting ||
        connState.status == ConnectionState.pairing;
    final driverReady = connState.virtualControllerActive;

    final Color dotColor;
    final String title;
    final String subtitle;

    if (isConnected) {
      if (driverReady) {
        dotColor = AppTheme.success;
        title = 'Connected to PC (${connState.latencyMs}ms)';
        subtitle = 'Virtual Xbox Controller ready';
      } else {
        dotColor = AppTheme.warning;
        title = 'Connected • Driver Missing';
        subtitle = 'Install ViGEmBus on Windows for game input';
      }
    } else if (isBusy) {
      dotColor = AppTheme.warning;
      title = 'Connecting to PC...';
      subtitle = '$pcAddress:$port';
    } else {
      dotColor = AppTheme.textMuted;
      title = 'Not Connected';
      subtitle = 'PC Hub: $pcAddress:$port';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isConnected
              ? (driverReady
                  ? AppTheme.success.withValues(alpha: 0.45)
                  : AppTheme.warning.withValues(alpha: 0.5))
              : AppTheme.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: dotColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isConnected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              color: dotColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: onOpenConnectionSettings,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                            color: dotColor, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (!isConnected) ...[
            OutlinedButton(
              onPressed: isBusy ? null : onConnect,
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(isBusy ? '...' : 'Connect',
                  style: const TextStyle(fontSize: 11.5)),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: onScanQr,
              icon: Icon(Icons.qr_code_scanner_rounded,
                  color: Theme.of(context).colorScheme.primary, size: 20),
              tooltip: 'Scan Windows Hub QR Code',
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
          ] else
            TextButton(
              onPressed: onDisconnect,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Disconnect', style: TextStyle(fontSize: 11.5)),
            ),
        ],
      ),
    );
  }
}

// ── Game Profile Bar ──────────────────────────────────────────────────────────
class _GameProfileBar extends StatelessWidget {
  final GameProfile profile;
  final VoidCallback onTap;

  const _GameProfileBar({required this.profile, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Icon(profile.icon, color: accent, size: 17),
            const SizedBox(width: 8),
            const Text(
              'Game Profile: ',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            Expanded(
              child: Text(
                profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppTheme.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}

// ── 2-Column Controller Card (Default or Custom) ──────────────────────────────
class _ControllerGridCard extends StatelessWidget {
  final LayoutModel layout;
  final bool isDefault;
  final Color accent;
  final String description;
  final VoidCallback onTap;
  final List<PopupMenuEntry<String>> Function(BuildContext) menuBuilder;
  final void Function(String action) onMenuAction;

  const _ControllerGridCard({
    required this.layout,
    required this.isDefault,
    required this.accent,
    required this.description,
    required this.onTap,
    required this.menuBuilder,
    required this.onMenuAction,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = isDefault ? accent : AppTheme.success;
    final badgeLabel = isDefault ? 'DEFAULT' : 'CUSTOM';

    return Material(
      color: AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top badge & quick actions menu
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: badgeColor.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        badgeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: badgeColor,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      iconSize: 18,
                      color: AppTheme.surfaceCard,
                      icon: const Icon(Icons.more_vert_rounded,
                          color: AppTheme.textSecondary, size: 18),
                      tooltip: 'Controller options',
                      onSelected: onMenuAction,
                      itemBuilder: menuBuilder,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Visual Vector Preview
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ControllerLayoutPreview(
                    layout: layout,
                    accent: isDefault ? accent : AppTheme.cyan,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Controller Name & Short Description
              Text(
                layout.name,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 10.5,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── "+ Create Controller" Card inside 2-column Grid ───────────────────────────
class _CreateControllerGridCard extends StatelessWidget {
  final Color accent;
  final VoidCallback onTap;

  const _CreateControllerGridCard({
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent.withValues(alpha: 0.55), width: 1.3),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                ),
                child: Icon(Icons.add_rounded, color: accent, size: 24),
              ),
              const SizedBox(height: 10),
              Text(
                '+ Create Controller',
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              const Text(
                'Blank canvas or template',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 10.5,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty State when user has 0 Custom Controllers ────────────────────────────
class _EmptyCustomControllersCard extends StatelessWidget {
  final Color accent;
  final VoidCallback onCreate;

  const _EmptyCustomControllersCard({
    required this.accent,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.dashboard_customize_outlined,
                color: accent, size: 24),
          ),
          const SizedBox(height: 10),
          const Text(
            'No Custom Controllers Yet',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          const Text(
            'Build your own controller from a blank layout or customize any default template.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
              height: 1.35,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onCreate,
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              '+ Create Controller',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _StartOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _StartOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : AppTheme.border,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: selected ? accent : AppTheme.textMuted, size: 18),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
