import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../src/localization/app_localizations.dart';
import '../src/settings/settings_controller.dart';
import '../src/theme/app_theme.dart';
import '../utility/startup_load.dart';
import '../utility/startup_snippets.dart';
import 'common/load_progress_body.dart';

/// 200 ms cover fade. Zero when the platform asks for reduced motion.
Duration startupRevealDuration(BuildContext context) {
  return MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 200);
}

/// First Flutter frame: theme + holding cover. No router and no shell.
///
/// Hive, Firebase, and App Check start after this paints. A bootstrap failure
/// stays on this cover with the usual load-error pattern.
class StartupHoldingApp extends StatelessWidget {
  const StartupHoldingApp({
    super.key,
    required this.settingsController,
    this.error,
    this.errorStackTrace,
    this.onRetry,
  });

  final SettingsController settingsController;
  final Object? error;
  final StackTrace? errorStackTrace;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settingsController,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          title: 'CTRIM',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settingsController.themeMode,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (BuildContext context) {
              final l10n = AppLocalizations.of(context)!;
              return StartupScreen(
                title: l10n.startupTitle,
                message: l10n.startupPreparing,
                completedSteps: 0,
                totalSteps: 0,
                error: error,
                errorStackTrace: errorStackTrace,
                onRetry: onRetry,
              );
            },
          ),
        );
      },
    );
  }
}

/// Covers the shell until [loadStartup] finishes, then reveals [child].
///
/// The child stays mounted so the router keeps the incoming URL. Pointers and
/// semantics stay blocked until the cover has faded. The crest settles slightly
/// while that 200 ms fade runs.
class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    required this.title,
    required this.messageFor,
    required this.loadStartup,
    required this.child,
  });

  final String title;
  final String Function(StartupLoadStep step) messageFor;
  final Future<void> Function(StartupProgressReporter onProgress) loadStartup;
  final Widget child;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate>
    with SingleTickerProviderStateMixin {
  bool _ready = false;
  bool _revealed = false;
  bool _started = false;
  StartupLoadStep _step = StartupLoadStep.opening;
  int _completed = 0;
  int _total = 0;
  late final AnimationController _reveal;

  @override
  void initState() {
    super.initState();
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(_onRevealTick);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Duration next = startupRevealDuration(context);
    if (_reveal.duration != next) {
      _reveal.duration = next;
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_started) return;
    _started = true;
    try {
      await widget.loadStartup(({
        required int completed,
        required int total,
        required StartupLoadStep step,
      }) {
        if (!mounted || _ready) return;
        setState(() {
          _completed = completed;
          _total = total;
          _step = step;
        });
      });
    } catch (e) {
      debugPrint('Startup load failed: $e');
    } finally {
      if (mounted) {
        _revealShell();
      }
    }
  }

  void _onRevealTick() {
    if (_reveal.value >= 1 && mounted && !_revealed) {
      setState(() => _revealed = true);
    }
  }

  void _revealShell() {
    setState(() => _ready = true);
    if (_reveal.duration == Duration.zero) {
      setState(() => _revealed = true);
      return;
    }
    _reveal.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          ignoring: !_revealed,
          child: ExcludeSemantics(
            excluding: !_revealed,
            child: widget.child,
          ),
        ),
        if (!_revealed)
          Positioned.fill(
            child: FadeTransition(
              opacity: Tween<double>(begin: 1, end: 0).animate(_reveal),
              child: AbsorbPointer(
                child: StartupScreen(
                  title: widget.title,
                  message: widget.messageFor(_step),
                  completedSteps: _completed,
                  totalSteps: _total,
                  reveal: _reveal,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Logo, title, and progress shown while the app opens.
///
/// [totalSteps] of 0 draws an indeterminate bar (bootstrap). Fetch work uses
/// a determinate 3- or 4-step bar.
class StartupScreen extends StatelessWidget {
  const StartupScreen({
    super.key,
    required this.title,
    required this.message,
    required this.completedSteps,
    required this.totalSteps,
    this.error,
    this.errorStackTrace,
    this.onRetry,
    this.reveal,
  });

  final String title;
  final String message;
  final int completedSteps;
  final int totalSteps;
  final Object? error;
  final StackTrace? errorStackTrace;
  final VoidCallback? onRetry;

  /// 0 while the cover holds; 1 when the fade has finished.
  final Animation<double>? reveal;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primary.withValues(alpha: 0.12),
              colorScheme.secondary.withValues(alpha: 0.12),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _StartupLogo(
                  colorScheme: colorScheme,
                  reveal: reveal,
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
                LoadProgressBody(
                  message: message,
                  completedSteps: completedSteps,
                  totalSteps: totalSteps,
                  error: error,
                  errorStackTrace: errorStackTrace,
                  onRetry: onRetry,
                ),
                if (error == null) const _StartupSnippetBand(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades in a verse or quote after a delay, then rotates while the cover holds.
class _StartupSnippetBand extends StatefulWidget {
  const _StartupSnippetBand();

  @override
  State<_StartupSnippetBand> createState() => _StartupSnippetBandState();
}

class _StartupSnippetBandState extends State<_StartupSnippetBand>
    with TickerProviderStateMixin {
  Timer? _appear;
  Timer? _rotate;
  int _index = 0;
  int? _previousIndex;
  bool _shown = false;
  late final AnimationController _fade;
  late final AnimationController _cross;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(
      vsync: this,
      duration: StartupSnippets.fade,
    );
    _cross = AnimationController(
      vsync: this,
      duration: StartupSnippets.fade,
      value: 1,
    )..addStatusListener(_onCrossStatus);
    _appear = Timer(StartupSnippets.appearAfter, _onAppear);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Duration next = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : StartupSnippets.fade;
    if (_fade.duration != next) {
      _fade.duration = next;
    }
    if (_cross.duration != next) {
      _cross.duration = next;
    }
  }

  @override
  void dispose() {
    _appear?.cancel();
    _rotate?.cancel();
    _cross.removeStatusListener(_onCrossStatus);
    _fade.dispose();
    _cross.dispose();
    super.dispose();
  }

  void _onAppear() {
    if (!mounted) return;
    setState(() => _shown = true);
    if (_fade.duration == Duration.zero) {
      _fade.value = 1;
    } else {
      _fade.forward(from: 0);
    }
    _rotate = Timer.periodic(StartupSnippets.rotateEvery, (_) => _onRotate());
  }

  void _onRotate() {
    if (!mounted || !_shown) return;
    final int next = StartupSnippets.nextIndex(_index);
    if (_cross.duration == Duration.zero) {
      setState(() {
        _previousIndex = null;
        _index = next;
      });
      return;
    }
    setState(() {
      _previousIndex = _index;
      _index = next;
    });
    _cross.forward(from: 0);
  }

  void _onCrossStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        mounted &&
        _previousIndex != null) {
      setState(() => _previousIndex = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_shown) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    if (l10n == null) return const SizedBox.shrink();

    final items = StartupSnippets.placeholders(l10n);
    if (items.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final current = _StartupSnippetText(
      snippet: StartupSnippets.at(items, _index),
      colorScheme: colorScheme,
    );
    final previous = _previousIndex;

    return FadeTransition(
      opacity: _fade,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: previous == null
              ? current
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    FadeTransition(
                      opacity: Tween<double>(begin: 1, end: 0).animate(_cross),
                      child: _StartupSnippetText(
                        snippet: StartupSnippets.at(items, previous),
                        colorScheme: colorScheme,
                      ),
                    ),
                    FadeTransition(
                      opacity: _cross,
                      child: current,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _StartupSnippetText extends StatelessWidget {
  const _StartupSnippetText({
    super.key,
    required this.snippet,
    required this.colorScheme,
  });

  final StartupSnippet snippet;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          snippet.body,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.sourceSerif4(
            fontSize: 16,
            fontStyle: FontStyle.italic,
            height: 1.35,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          snippet.attribution,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _StartupLogo extends StatelessWidget {
  const _StartupLogo({
    required this.colorScheme,
    this.reveal,
  });

  final ColorScheme colorScheme;
  final Animation<double>? reveal;

  @override
  Widget build(BuildContext context) {
    final crest = Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Image.asset(
          'assets/images/ctrim_logo.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.church_rounded,
              size: 48,
              color: colorScheme.onPrimaryContainer,
            );
          },
        ),
      ),
    );

    final animation = reveal;
    if (animation == null) return crest;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Transform.scale(
          scale: 1 - (0.08 * animation.value),
          child: child,
        );
      },
      child: crest,
    );
  }
}
