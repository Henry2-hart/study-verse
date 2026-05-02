import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/services/remote_config_service.dart';
import '../../../../core/startup/startup_coordinator.dart';
import '../../../app_update/presentation/widgets/update_prompt_panel.dart';
import '../../../app_update/update_manager.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _minimumSplashDuration = Duration(milliseconds: 1800);

  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;
  late final RemoteConfigService _remoteConfig;
  late final UpdateManager _updateManager;
  late final StartupCoordinator _startupCoordinator;

  AppUpdateInfo? _updateInfo;
  String? _nextRoute;
  bool _openingStore = false;

  @override
  void initState() {
    super.initState();

    _remoteConfig = RemoteConfigService();
    _updateManager = UpdateManager(_remoteConfig);
    _startupCoordinator = StartupCoordinator(updateManager: _updateManager);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
    );

    _logoScale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      ),
    );

    _textOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
    );

    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
    _startAppFlow();
  }

  Future<void> _startAppFlow({
    bool ignoreDismissedOptional = false,
    bool forceUpdateCheck = false,
  }) async {
    final startedAt = DateTime.now();

    setState(() {
      _updateInfo = null;
      _openingStore = false;
    });

    final decision = await _startupCoordinator.resolve(
      ignoreDismissedOptional: ignoreDismissedOptional,
      forceUpdateCheck: forceUpdateCheck,
    );
    final elapsed = DateTime.now().difference(startedAt);
    if (elapsed < _minimumSplashDuration) {
      await Future<void>.delayed(_minimumSplashDuration - elapsed);
    }

    if (!mounted) {
      return;
    }

    _nextRoute = decision.destination;

    if (decision.hasUpdatePrompt) {
      setState(() {
        _updateInfo = decision.updateInfo;
      });
      return;
    }

    context.go(decision.destination);
  }

  Future<void> _openUpdate() async {
    final updateInfo = _updateInfo;
    final uri = updateInfo?.updateUri;
    if (uri == null) {
      _showMessage('The update link is not configured yet.');
      return;
    }

    setState(() => _openingStore = true);

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!mounted) {
      return;
    }

    setState(() => _openingStore = false);

    if (!opened) {
      _showMessage('Could not open the update link.');
    }
  }

  Future<void> _dismissOptionalUpdate() async {
    final updateInfo = _updateInfo;
    if (updateInfo != null) {
      await _updateManager.dismissOptionalUpdate(updateInfo);
    }

    if (!mounted) {
      return;
    }

    context.go(_nextRoute ?? StartupCoordinator.nextAppRoute());
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: _logoOpacity,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: Image.asset(
                          'assets/logo.png',
                          width: 170,
                          height: 160,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    SlideTransition(
                      position: _textSlide,
                      child: FadeTransition(
                        opacity: _textOpacity,
                        child: Text(
                          'your ultimate companion to academic excellence',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.playfairDisplay(
                            textStyle:
                                theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 16,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _SplashLoadingDots(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.62,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_updateInfo != null)
            UpdatePromptPanel(
              updateInfo: _updateInfo!,
              onUpdate: _openUpdate,
              onLater: _dismissOptionalUpdate,
              onRetry: () => _startAppFlow(
                ignoreDismissedOptional: true,
                forceUpdateCheck: true,
              ),
              isOpeningStore: _openingStore,
            ),
        ],
      ),
    );
  }
}

class _SplashLoadingDots extends StatefulWidget {
  const _SplashLoadingDots({required this.color});

  final Color color;

  @override
  State<_SplashLoadingDots> createState() => _SplashLoadingDotsState();
}

class _SplashLoadingDotsState extends State<_SplashLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase = (_controller.value + index * 0.18) % 1.0;
            final lift = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
            final opacity = 0.35 + lift * 0.65;

            return Transform.translate(
              offset: Offset(0, -4 * lift),
              child: Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: opacity),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
