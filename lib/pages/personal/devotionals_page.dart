import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../firebase/db_managers/devotional_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/devotional_journal.dart';
import '../../models/devotional_plan.dart';
import '../../models/user.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/cell_group_roster_cache.dart';
import '../../utility/devotional_access.dart';
import '../../utility/devotional_journal_template.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/devotional_page_layout.dart';
import '../../utility/devotional_reading_links.dart';
import '../../utility/devotional_reminder.dart';
import '../../utility/devotional_session_cache.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/landing_photo_urls.dart';
import '../../utility/pdf_file_share.dart';
import '../../utility/quill_pdf_export.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/notifications/notification_permission_prompt.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/media/landing_photo_band.dart';
import '../../widgets/quill_editor_wrapper.dart';
import '../../widgets/responsive_content.dart';

@visibleForTesting
Future<DevotionalPlan?> Function()? debugDevotionalFetchPlan;

@visibleForTesting
Future<DevotionalDay?> Function(String date)? debugDevotionalFetchDay;

@visibleForTesting
Future<DevotionalMember?> Function(String userId)? debugDevotionalFetchMember;

@visibleForTesting
Future<DevotionalJournalEntry?> Function({
  required String userId,
  required String date,
})? debugDevotionalFetchJournal;

@visibleForTesting
Future<Map<String, DevotionalProgress>> Function({
  required String userId,
  required Iterable<String> dates,
})? debugDevotionalFetchProgress;

@visibleForTesting
Future<Map<String, DevotionalDay>> Function(Iterable<String> dates)?
    debugDevotionalFetchDays;

@visibleForTesting
Future<void> Function()? debugDevotionalOptIn;

@visibleForTesting
Future<void> Function({
  required bool enabled,
  required String time,
})? debugDevotionalSaveReminder;

@visibleForTesting
Future<void> Function({
  required String userId,
  required String date,
  required List<dynamic> body,
})? debugDevotionalSaveDraft;

@visibleForTesting
Future<void> Function({
  required String userId,
  required String date,
  required List<dynamic> body,
})? debugDevotionalSubmit;

@visibleForTesting
Future<bool> Function({required bool gateway})? debugDevotionalOpenChapter;

/// Personal journal: today's church chapter, drafts, and the late-log week.
class DevotionalsPage extends StatefulWidget {
  const DevotionalsPage({
    super.key,
    this.date,
  });

  /// London `yyyy-MM-dd`. Null opens today.
  final String? date;

  @override
  State<DevotionalsPage> createState() => _DevotionalsPageState();
}

class _DevotionalsPageState extends State<DevotionalsPage>
    with SingleTickerProviderStateMixin {
  final DevotionalDBManager _db = DevotionalDBManager();
  final CloudFunctionManager _functions = CloudFunctionManager();
  final GlobalKey<QuillEditorWidgetState> _editorKey =
      GlobalKey<QuillEditorWidgetState>();
  final GlobalKey _journalCardKey = GlobalKey();
  final GlobalKey _sharePdfButtonKey = GlobalKey();

  bool _loading = true;
  bool _saving = false;
  bool _savingDraft = false;
  bool _submitting = false;
  Object? _error;
  bool _started = false;
  bool _optedIn = false;
  bool _canStart = false;
  bool _reminderEnabled = false;
  String _reminderTime = DevotionalReminder.defaultTime;
  DevotionalPlan? _plan;
  DevotionalDay? _day;
  DevotionalJournalEntry? _journal;
  Map<String, DevotionalProgress> _progress = const {};
  Map<String, DevotionalDay> _recentDays = const {};
  List<dynamic> _body = DevotionalJournalTemplate.defaultJson(
    date: DevotionalLondonDate.todayIso(),
  );
  String _translationId = DevotionalReadingLinks.defaultTranslationId;
  String _openDate = '';
  bool _openedChapter = false;
  bool _displayOpenedChapter = false;
  bool _displayReminderEnabled = false;
  bool _recentDaysExpanded = false;
  bool _layoutAnimating = false;
  late final AnimationController _layoutFade;
  late final Animation<double> _layoutOpacity;
  late final Animation<Offset> _layoutSlide;

  @override
  void initState() {
    super.initState();
    _layoutFade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      value: 1,
    );
    _layoutOpacity = CurvedAnimation(
      parent: _layoutFade,
      curve: Curves.easeOutCubic,
    );
    _layoutSlide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _layoutFade,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _layoutFade.duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    if (_started) return;
    _started = true;
    final appContext = Provider.of<AppContext>(context, listen: false);
    _translationId = appContext.sharedPref.devotionalTranslation;
    _hydrateFromCache();
    _load();
  }

  @override
  void dispose() {
    _layoutFade.dispose();
    super.dispose();
  }

  String get _today => DevotionalLondonDate.todayIso();

  String get _journalChapter => _day?.reference ?? '';

  String get _requestedDate {
    final raw = (widget.date ?? '').trim();
    if (raw.isEmpty) return _today;
    return raw;
  }

  String _resolvedOpenDate() {
    var openDate = _requestedDate;
    if (!DevotionalLondonDate.inLateWindow(openDate, today: _today)) {
      openDate = _today;
    }
    return openDate;
  }

  void _bindCache(AppContext appContext) {
    DevotionalSessionCache.bindViewer(
      authId: appContext.currentUser.authID,
      userId: appContext.currentUser.id,
    );
    DevotionalSessionCache.pruneToWindow(_today);
  }

  void _hydrateFromCache() {
    final appContext = Provider.of<AppContext>(context, listen: false);
    _bindCache(appContext);
    final snapshot = DevotionalSessionCache.pageSnapshot(
      openDate: _resolvedOpenDate(),
      today: _today,
    );
    if (snapshot == null) return;
    _applySnapshot(snapshot);
    _loading = false;
    _error = null;
  }

  void _applySnapshot(DevotionalPageSnapshot snapshot) {
    final opening = snapshot.journal?.submitted == true
        ? snapshot.journal!.body.toList()
        : DevotionalJournalTemplate.openingBody(
            date: snapshot.openDate,
            chapter: snapshot.day?.reference ?? '',
            stored: snapshot.journal?.body,
          );
    _canStart = snapshot.canStart;
    _optedIn = snapshot.optedIn;
    _reminderEnabled = snapshot.member?.reminderEnabled == true;
    _reminderTime =
        snapshot.member?.reminderTime ?? DevotionalReminder.defaultTime;
    _plan = snapshot.plan;
    _day = snapshot.day;
    _journal = snapshot.journal == null
        ? null
        : DevotionalJournalEntry(
            date: snapshot.journal!.date,
            body: opening,
            updatedAt: snapshot.journal!.updatedAt,
            submittedAt: snapshot.journal!.submittedAt,
          );
    _progress = snapshot.progress;
    _recentDays = snapshot.recentDays;
    if (_openDate.isNotEmpty && _openDate != snapshot.openDate) {
      _openedChapter = false;
    }
    _openDate = snapshot.openDate;
    _body = opening;
    _revealRecentDaysIfNeeded();
    _snapLayoutFlags();
  }

  void _snapLayoutFlags() {
    _displayOpenedChapter = _openedChapter;
    _displayReminderEnabled = _reminderEnabled;
  }

  Future<void> _load() async {
    final paintedFromCache = !_loading;
    if (!paintedFromCache) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final appContext = Provider.of<AppContext>(context, listen: false);
      _bindCache(appContext);
      final user = appContext.currentUser;
      final listedLeader = DevotionalAccess.isListedLeader(
        user: user,
        groups: appContext.allCellGroups,
      );
      final mayNeedRoster = !user.isLeader && !listedLeader;
      final rosterFuture = mayNeedRoster
          ? CellGroupRosterCache.ensureLoaded(
              appContext.allCellGroups.map((group) => group.id),
            )
          : Future<void>.value();
      final planFuture = debugDevotionalFetchPlan != null
          ? debugDevotionalFetchPlan!()
          : _db.fetchPlan();
      final memberFuture = debugDevotionalFetchMember != null
          ? debugDevotionalFetchMember!(user.id)
          : _db.fetchMember(user.id);
      final plan = await planFuture;
      final member = await memberFuture;
      final optedIn = member?.optedIn == true;
      var canStart = DevotionalAccess.canStart(
        user: user,
        guest: appContext.isCurrentUserGuest,
        belongsToCellGroup: false,
        listedLeader: listedLeader,
      );
      if (!optedIn) {
        await rosterFuture;
        final memberGroups = CellGroupRosterCache.groupsForUser(
          user: user,
          catalogue: appContext.allCellGroups,
        );
        canStart = DevotionalAccess.canStart(
          user: user,
          guest: appContext.isCurrentUserGuest,
          belongsToCellGroup: memberGroups.isNotEmpty,
          listedLeader: listedLeader,
        );
      }
      final reminderEnabled = member?.reminderEnabled == true;
      final reminderTime =
          member?.reminderTime ?? DevotionalReminder.defaultTime;
      final window = DevotionalLondonDate.recentWindow(today: _today);
      final openDate = _resolvedOpenDate();
      DevotionalDay? day;
      DevotionalJournalEntry? journal;
      Map<String, DevotionalProgress> progress = const {};
      Map<String, DevotionalDay> recentDays = const {};
      if (optedIn) {
        final dayFuture = debugDevotionalFetchDay != null
            ? debugDevotionalFetchDay!(openDate)
            : _db.fetchDay(openDate);
        final journalFuture = debugDevotionalFetchJournal != null
            ? debugDevotionalFetchJournal!(
                userId: user.id,
                date: openDate,
              )
            : _db.fetchJournal(userId: user.id, date: openDate);
        final progressFuture = debugDevotionalFetchProgress != null
            ? debugDevotionalFetchProgress!(
                userId: user.id,
                dates: window,
              )
            : _db.fetchProgressInWindow(userId: user.id, dates: window);
        final daysFuture = debugDevotionalFetchDays != null
            ? debugDevotionalFetchDays!(window)
            : _db.fetchDays(window);
        day = await dayFuture;
        journal = await journalFuture;
        progress = await progressFuture;
        recentDays = await daysFuture;
      }
      DevotionalSessionCache.putPlan(plan);
      DevotionalSessionCache.putMember(member);
      DevotionalSessionCache.putCanStart(canStart);
      if (optedIn) {
        DevotionalSessionCache.putDays(recentDays, today: _today);
        DevotionalSessionCache.putDay(openDate, day);
        DevotionalSessionCache.putJournal(date: openDate, journal: journal);
        DevotionalSessionCache.putProgress(progress, today: _today);
      }
      if (!mounted) return;
      final keepLocalDraft =
          paintedFromCache && _dirty && journal?.submitted != true;
      final opening = journal?.submitted == true
          ? journal!.body.toList()
          : DevotionalJournalTemplate.openingBody(
              date: openDate,
              chapter: day?.reference ?? '',
              stored: journal?.body,
            );
      setState(() {
        _canStart = canStart;
        _optedIn = optedIn;
        _reminderEnabled = reminderEnabled;
        _reminderTime = reminderTime;
        _plan = plan;
        _day = day;
        if (!keepLocalDraft) {
          _journal = journal == null
              ? null
              : DevotionalJournalEntry(
                  date: journal.date,
                  body: opening,
                  updatedAt: journal.updatedAt,
                  submittedAt: journal.submittedAt,
                );
          _body = opening;
        }
        _progress = progress;
        _recentDays = recentDays;
        if (_openDate.isNotEmpty && _openDate != openDate) {
          _openedChapter = false;
        }
        _openDate = openDate;
        _revealRecentDaysIfNeeded();
        if (!_layoutAnimating) _snapLayoutFlags();
        _loading = false;
        _error = null;
      });
    } catch (error, stack) {
      if (!mounted) return;
      if (paintedFromCache) return;
      setState(() {
        _error = LoadFailure.capture(error, stack);
        _loading = false;
      });
    }
  }

  List<dynamic> _currentBody() {
    return _editorKey.currentState?.getDocumentJson() ?? _body;
  }

  bool get _submitted => _journal?.submitted == true;

  bool get _dirty {
    if (_submitted) return false;
    return DevotionalJournalTemplate.normalize(_currentBody()) !=
        DevotionalJournalTemplate.normalize(_journal?.body ?? _body);
  }

  bool _canExportJournal({
    required User user,
    required bool outsideWindow,
  }) {
    if (_loading || _error != null) return false;
    if (!DevotionalAccess.showsJournal(
      guest: false,
      profileActive: user.isProfileActive,
      placeholder: user.isPlaceholder,
    )) {
      return false;
    }
    if (outsideWindow || !_optedIn) return false;
    final plan = _plan;
    if (plan == null) return false;
    if (DevotionalLondonDate.daysBetween(_today, plan.startDate) > 0) {
      return false;
    }
    return true;
  }

  Future<void> _exportJournalPdf() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.devotionalsSharePdfConfirmTitle,
      content: l10n.devotionalsSharePdfConfirmBody,
      confirmText: l10n.devotionalsSharePdfConfirmAction,
      cancelText: l10n.cancel,
      icon: Icons.picture_as_pdf_outlined,
    );
    if (!confirmed || !mounted) return;

    Uint8List? bytes;
    final built = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.sharePdfPreparing,
      action: () async {
        bytes = await QuillPdfExport.journalPdf(
          body: _currentBody(),
          pictureFailedMessage: l10n.sharePdfPictureFailed,
        );
      },
    );
    if (!built || bytes == null || !mounted) return;

    final box =
        _sharePdfButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    final method = await PdfFileShare.share(
      bytes: bytes!,
      filename: QuillPdfExport.journalFilename(_openDate),
      sharePositionOrigin: origin,
      subject: l10n.devotionalsTitle,
    );
    if (method == null || !mounted) return;
    Provider.of<AppContext>(context, listen: false).analytics.logShare(
          contentType: 'devotional_journal_pdf',
          method: method,
          itemId: _openDate,
        );
  }

  Future<bool> _confirmLeave() async {
    if (!_dirty) return true;
    return DialogManager.discardChanges(context: context);
  }

  Future<void> _optIn() async {
    setState(() => _saving = true);
    try {
      if (debugDevotionalOptIn != null) {
        await debugDevotionalOptIn!();
      } else {
        await _functions.optInDevotional();
      }
      if (!mounted) return;
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalOptIn();
      DevotionalSessionCache.invalidateMember();
      if (mounted) {
        setState(() {
          _loading = true;
          _error = null;
        });
      }
      await _load();
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveDraft() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final body = _currentBody();
    setState(() {
      _saving = true;
      _savingDraft = true;
    });
    try {
      if (debugDevotionalSaveDraft != null) {
        await debugDevotionalSaveDraft!(
          userId: appContext.currentUser.id,
          date: _openDate,
          body: body,
        );
      } else {
        await _db.saveDraft(
          userId: appContext.currentUser.id,
          date: _openDate,
          body: body,
        );
      }
      if (!mounted) return;
      final now = DateTime.now();
      final progress = DevotionalProgress(
        date: _openDate,
        startedAt: _progress[_openDate]?.startedAt ?? now,
        submittedAt: _progress[_openDate]?.submittedAt,
        updatedAt: now,
      );
      final journal = DevotionalJournalEntry(
        date: _openDate,
        body: body,
        updatedAt: now,
      );
      DevotionalSessionCache.putJournal(date: _openDate, journal: journal);
      DevotionalSessionCache.putProgress(
        {..._progress, _openDate: progress},
        today: _today,
      );
      setState(() {
        _body = body;
        _journal = journal;
        _progress = {
          ..._progress,
          _openDate: progress,
        };
      });
      DialogManager.showSnackBar(
        context: context,
        message: AppLocalizations.of(context)!.devotionalsDraftSaved,
      );
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _savingDraft = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final body = _currentBody();
    if (!DevotionalJournalTemplate.differsFromDefault(
      body,
      date: _openDate,
      chapter: _journalChapter,
    )) {
      return;
    }
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.devotionalsSubmitConfirmTitle,
      content: l10n.devotionalsSubmitConfirmBody,
      confirmText: l10n.devotionalsSubmit,
    );
    if (!confirmed || !mounted) return;
    final appContext = Provider.of<AppContext>(context, listen: false);
    setState(() {
      _saving = true;
      _submitting = true;
    });
    try {
      if (debugDevotionalSubmit != null) {
        await debugDevotionalSubmit!(
          userId: appContext.currentUser.id,
          date: _openDate,
          body: body,
        );
      } else {
        await _db.submit(
          userId: appContext.currentUser.id,
          date: _openDate,
          body: body,
        );
      }
      if (!mounted) return;
      appContext.analytics.logDevotionalSubmit(_openDate);
      final now = DateTime.now();
      final journal = DevotionalJournalEntry(
        date: _openDate,
        body: body,
        updatedAt: now,
        submittedAt: now,
      );
      final progress = DevotionalProgress(
        date: _openDate,
        startedAt: _progress[_openDate]?.startedAt ?? now,
        submittedAt: now,
        updatedAt: now,
      );
      DevotionalSessionCache.putJournal(date: _openDate, journal: journal);
      DevotionalSessionCache.putProgress(
        {..._progress, _openDate: progress},
        today: _today,
      );
      setState(() {
        _body = body;
        _journal = journal;
        _progress = {
          ..._progress,
          _openDate: progress,
        };
      });
      DialogManager.showSnackBar(
        context: context,
        message: l10n.devotionalsSubmittedSnack,
      );
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _submitting = false;
        });
      }
    }
  }

  Future<void> _openChapter({required bool gateway}) async {
    final chapter = _day?.chapterRef;
    if (chapter == null) return;
    final translation = DevotionalReadingLinks.byId(_translationId);
    final primary = gateway
        ? DevotionalReadingLinks.bibleGatewayUrl(
            chapter: chapter,
            translation: translation,
          )
        : DevotionalReadingLinks.youVersionUrl(
            chapter: chapter,
            translation: translation,
          );
    var opened = false;
    if (debugDevotionalOpenChapter != null) {
      opened = await debugDevotionalOpenChapter!(gateway: gateway);
    } else {
      try {
        opened = await launchUrlString(
          primary,
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        opened = false;
      }
      if (!opened && !gateway) {
        try {
          opened = await launchUrlString(
            DevotionalReadingLinks.bibleGatewayUrl(
              chapter: chapter,
              translation: translation,
            ),
            mode: LaunchMode.externalApplication,
          );
        } catch (_) {
          opened = false;
        }
      }
    }
    if (!mounted) return;
    if (opened) {
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalRead(translation.id);
      setState(() => _openedChapter = true);
      await _animateLayoutIfNeeded();
      if (mounted) _revealJournalAfterRead();
      return;
    }
    DialogManager.showSnackBar(
      context: context,
      message: AppLocalizations.of(context)!.devotionalsReadFailed,
      isError: true,
    );
  }

  Future<void> _saveReminder({
    required bool enabled,
    required String time,
  }) async {
    final clock = DevotionalReminder.normalizeTime(time);
    setState(() => _saving = true);
    try {
      if (enabled && debugDevotionalSaveReminder == null && mounted) {
        final appContext = Provider.of<AppContext>(context, listen: false);
        try {
          await NotificationPermissionPrompt.maybePromptAfterAuth(
            context: context,
            prefs: appContext.sharedPref,
            authId: appContext.currentUser.authID,
          );
        } catch (error) {
          debugPrint(
            'Devotional reminder permission prompt failed: $error',
          );
        }
      }
      if (debugDevotionalSaveReminder != null) {
        await debugDevotionalSaveReminder!(enabled: enabled, time: clock);
      } else {
        await _functions.setDevotionalReminder(
          enabled: enabled,
          time: clock,
        );
      }
      if (!mounted) return;
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalReminder(enabled: enabled);
      final previous = DevotionalSessionCache.member;
      if (previous != null) {
        DevotionalSessionCache.putMember(
          DevotionalMember(
            userId: previous.userId,
            authId: previous.authId,
            optedInAt: previous.optedInAt,
            noteReaderAuthIds: previous.noteReaderAuthIds,
            reminderEnabled: enabled,
            reminderTime: clock,
          ),
        );
      }
      setState(() {
        _reminderEnabled = enabled;
        _reminderTime = clock;
      });
      await _animateLayoutIfNeeded();
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: DevotionalReminder.timeOfDay(_reminderTime),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null || !mounted) return;
    await _saveReminder(
      enabled: true,
      time: DevotionalReminder.fromTimeOfDay(picked),
    );
  }

  Future<void> _openPlanDate(String date) async {
    if (date == _openDate) return;
    if (!await _confirmLeave()) return;
    if (!mounted) return;
    await AppLinks.openPersonalDevotionalDay(context, date: date);
    if (mounted) _load();
  }

  String _statusLabel(AppLocalizations l10n, String date) {
    final row = _progress[date];
    if (row?.submitted == true) return l10n.devotionalsSubmitted;
    if (row?.started == true) return l10n.devotionalsDraft;
    return l10n.devotionalsNotStarted;
  }

  String _formatDate(String iso) {
    final parsed = DevotionalLondonDate.parseIso(iso);
    if (parsed == null) return iso;
    return DateFormat.MMMEd().format(
      DateTime(parsed.year, parsed.month, parsed.day),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    context.select((AppContext c) => c.sessionEpoch);
    final user = Provider.of<AppContext>(context, listen: false).currentUser;
    final requested = _requestedDate;
    final outsideWindow = requested.isNotEmpty &&
        widget.date != null &&
        !DevotionalLondonDate.inLateWindow(requested, today: _today);
    final canExport = _canExportJournal(
      user: user,
      outsideWindow: outsideWindow,
    );

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmLeave() && mounted) {
          navigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
              leading: PermalinkAppBarLeading.homeOrNull(
                context,
                onLeave: _confirmLeave,
              ),
              title: Text(l10n.devotionalsTitle),
              actions: [
                if (canExport)
                  IconButton(
                    key: _sharePdfButtonKey,
                    tooltip: l10n.devotionalsSharePdfTooltip,
                    onPressed: _exportJournalPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                  ),
              ],
            ),
            if (_loading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.devotionalsLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.devotionalsLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                  error: _error,
                  onRetry: _load,
                ),
              )
            else
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LandingPhotoBand.hero(
                          imageUrl: LandingPhotoUrls.devotionalsLanding,
                          height: LandingPhotoBand.landingHeroHeightOf(context),
                          alignment: Alignment.center,
                        ),
                        const SizedBox(height: 24),
                        _buildBody(
                          l10n: l10n,
                          outsideWindow: outsideWindow,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody({
    required AppLocalizations l10n,
    required bool outsideWindow,
  }) {
    final user = Provider.of<AppContext>(context, listen: false).currentUser;
    if (!DevotionalAccess.showsJournal(
      guest: false,
      profileActive: user.isProfileActive,
      placeholder: user.isPlaceholder,
    )) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsUnavailableTitle,
        body: l10n.devotionalsUnavailableBody,
      );
    }
    if (outsideWindow) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsTitle,
        body: l10n.devotionalsOutsideWindow,
      );
    }
    if (!_optedIn) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: _canStart
            ? l10n.devotionalsOptInTitle
            : l10n.devotionalsNeedGroupTitle,
        body: _canStart
            ? l10n.devotionalsOptInBody
            : l10n.devotionalsNeedGroupBody,
        action: _canStart
            ? FilledButton(
                onPressed: _saving ? null : _optIn,
                child: Text(l10n.devotionalsOptInAction),
              )
            : null,
      );
    }

    final plan = _plan;
    if (plan == null) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsPlanMissingTitle,
        body: l10n.devotionalsPlanMissingBody,
      );
    }
    if (DevotionalLondonDate.daysBetween(_today, plan.startDate) > 0) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsTitle,
        body: l10n.devotionalsPlanStartsOn(_formatDate(plan.startDate)),
      );
    }

    final sections = DevotionalPageLayout.sections(
      openedChapter: _displayOpenedChapter,
      reminderEnabled: _displayReminderEnabled,
    );
    final cards = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          KeyedSubtree(
            key: ValueKey(sections[i]),
            child: _sectionCard(l10n, sections[i]),
          ),
        ],
      ],
    );
    if (MediaQuery.disableAnimationsOf(context)) return cards;
    return FadeTransition(
      opacity: _layoutOpacity,
      child: SlideTransition(
        position: _layoutSlide,
        child: cards,
      ),
    );
  }

  Future<void> _animateLayoutIfNeeded() async {
    final targetKey = DevotionalPageLayout.orderKey(
      openedChapter: _openedChapter,
      reminderEnabled: _reminderEnabled,
    );
    final displayKey = DevotionalPageLayout.orderKey(
      openedChapter: _displayOpenedChapter,
      reminderEnabled: _displayReminderEnabled,
    );
    if (targetKey == displayKey) {
      _displayOpenedChapter = _openedChapter;
      _displayReminderEnabled = _reminderEnabled;
      return;
    }
    if (_layoutAnimating) return;
    _layoutAnimating = true;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!reduceMotion) {
      await _layoutFade.reverse();
    }
    if (!mounted) return;
    setState(_snapLayoutFlags);
    if (reduceMotion) {
      _layoutFade.value = 1;
    } else {
      await _layoutFade.forward();
    }
    if (!mounted) return;
    _layoutAnimating = false;
    final stillPending = DevotionalPageLayout.orderKey(
          openedChapter: _openedChapter,
          reminderEnabled: _reminderEnabled,
        ) !=
        DevotionalPageLayout.orderKey(
          openedChapter: _displayOpenedChapter,
          reminderEnabled: _displayReminderEnabled,
        );
    if (stillPending) await _animateLayoutIfNeeded();
  }

  Widget _sectionCard(AppLocalizations l10n, DevotionalPageSection section) {
    switch (section) {
      case DevotionalPageSection.chapter:
        return _chapterCard(l10n);
      case DevotionalPageSection.reminder:
        return _reminderCard(l10n);
      case DevotionalPageSection.journal:
        return KeyedSubtree(
          key: _journalCardKey,
          child: _journalCard(l10n),
        );
      case DevotionalPageSection.recent:
        return _recentCard(l10n);
    }
  }

  void _revealJournalAfterRead() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final target = _journalCardKey.currentContext;
      if (target == null) return;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      await Scrollable.ensureVisible(
        target,
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: 0.04,
      );
    });
  }

  Widget _chapterCard(AppLocalizations l10n) {
    final day = _day;
    if (day == null || day.chapterRef == null) {
      return InfoSectionCard(
        icon: Icons.menu_book_outlined,
        title: _openDate == _today
            ? l10n.devotionalsToday
            : _formatDate(_openDate),
        content: Text(
          _openDate == _today
              ? l10n.devotionalsChapterNotReady
              : l10n.devotionalsChapterNotReadyDay,
        ),
      );
    }
    final reference = day.reference;
    return InfoSectionCard(
      icon: Icons.menu_book_outlined,
      title: reference,
      subtitle:
          _openDate == _today ? l10n.devotionalsToday : _formatDate(_openDate),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final row in DevotionalReadingLinks.catalogue)
                ColoredChip(
                  label: row.chipLabel,
                  selected: row.id == _translationId,
                  onTap: () {
                    setState(() => _translationId = row.id);
                    Provider.of<AppContext>(context, listen: false)
                        .sharedPref
                        .setDevotionalTranslation(row.id);
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _openChapter(gateway: false),
            child: Text(l10n.devotionalsReadChapter(reference)),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _openChapter(gateway: true),
            child: Text(l10n.devotionalsBibleGateway),
          ),
        ],
      ),
    );
  }

  Widget _reminderCard(AppLocalizations l10n) {
    return InfoSectionCard(
      icon: Icons.notifications_outlined,
      title: l10n.devotionalsReminderTitle,
      subtitle: _reminderEnabled
          ? l10n.devotionalsReminderOn(_reminderTime)
          : l10n.devotionalsReminderOff,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.devotionalsReminderHelp,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Switch(
              value: _reminderEnabled,
              onChanged: _saving
                  ? null
                  : (value) => _saveReminder(
                        enabled: value,
                        time: _reminderTime,
                      ),
            ),
          ),
          if (_reminderEnabled) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _saving ? null : _pickReminderTime,
              child: Text(l10n.devotionalsReminderTime(_reminderTime)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _journalCard(AppLocalizations l10n) {
    final submitted = _submitted;
    return InfoSectionCard(
      icon: Icons.edit_note_rounded,
      title: l10n.devotionalsJournalTitle,
      subtitle: submitted
          ? l10n.devotionalsSubmitted
          : (_progress[_openDate]?.started == true
              ? l10n.devotionalsDraft
              : l10n.devotionalsNotStarted),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (submitted)
            QuillViewerWidget(jsonContent: _body)
          else
            QuillEditorWidget(
              key: _editorKey,
              jsonContent: _body,
              expands: false,
              minHeight: 220,
              maxHeight: 420,
              showImageButton: true,
              onDocumentChanged: (json) => _body = json,
            ),
          if (!submitted) ...[
            const SizedBox(height: 8),
            Text(
              l10n.devotionalsImageHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: _saving ? null : _saveDraft,
              child: _savingDraft
                  ? _savingButtonChild(l10n.devotionalsSavingDraft)
                  : Text(l10n.devotionalsSaveDraft),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ||
                      !DevotionalJournalTemplate.differsFromDefault(
                        _currentBody(),
                        date: _openDate,
                        chapter: _journalChapter,
                      )
                  ? null
                  : _submit,
              child: _submitting
                  ? _savingButtonChild(l10n.devotionalsSubmitting)
                  : Text(l10n.devotionalsSubmit),
            ),
          ],
        ],
      ),
    );
  }

  Widget _savingButtonChild(String label) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }

  void _revealRecentDaysIfNeeded() {
    if (DevotionalLondonDate.recentPreviewHides(_openDate, today: _today)) {
      _recentDaysExpanded = true;
    }
  }

  Widget _recentCard(AppLocalizations l10n) {
    final dates = DevotionalLondonDate.recentPreview(
      today: _today,
      expanded: _recentDaysExpanded,
    );
    final canCollapse = _recentDaysExpanded &&
        !DevotionalLondonDate.recentPreviewHides(_openDate, today: _today);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return InfoSectionCard(
      icon: Icons.calendar_view_week_outlined,
      title: l10n.devotionalsRecentDays,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSize(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              children: [
                for (final date in dates) _recentDayRow(l10n, date),
              ],
            ),
          ),
          if (!_recentDaysExpanded || canCollapse)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  setState(() => _recentDaysExpanded = !_recentDaysExpanded);
                },
                child: Text(
                  _recentDaysExpanded
                      ? l10n.devotionalsShowFewerDays
                      : l10n.devotionalsShowMoreDays,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _recentDayRow(AppLocalizations l10n, String date) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: date == _openDate
            ? Theme.of(context)
                .colorScheme
                .primaryContainer
                .withValues(alpha: 0.45)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openPlanDate(date),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        date == _today
                            ? l10n.devotionalsToday
                            : _formatDate(date),
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        _recentDays[date]?.reference ??
                            (date == _today
                                ? l10n.devotionalsChapterNotReady
                                : l10n.devotionalsChapterNotReadyDay),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Text(_statusLabel(l10n, date)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
