import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/cell_group_db_manager.dart';
import '../../firebase/db_managers/event_db_manager.dart';
import '../../firebase/db_managers/survey_request_db_manager.dart';
import '../../models/cell_group.dart';
import '../../models/survey_request.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/cell_group_roster_cache.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/placeholder_user_permissions.dart';
import '../../utility/survey_recipients.dart';
import '../../utility/survey_session_cache.dart';
import '../../utility/survey_user_lookup.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/responsive_content.dart';
import '../personal/select_users_page.dart';
import 'select_survey_posts_page.dart';
import '../../utility/load_error_guidance.dart';

class EditCellGroupSurveyPage extends StatefulWidget {
  const EditCellGroupSurveyPage({
    super.key,
    required this.group,
    this.existing,
  });

  final CellGroup group;
  final SurveyRequest? existing;

  @override
  State<EditCellGroupSurveyPage> createState() =>
      _EditCellGroupSurveyPageState();
}

class _OptionField {
  _OptionField({required this.id, required String label})
      : controller = TextEditingController(text: label);

  final String id;
  final TextEditingController controller;

  void dispose() => controller.dispose();
}

class _QuestionField {
  _QuestionField({
    required this.id,
    required String text,
    this.required = true,
    this.type = SurveyQuestionType.shortText,
    List<_OptionField>? options,
  })  : controller = TextEditingController(text: text),
        options = options ?? [];

  final String id;
  final TextEditingController controller;
  bool required;
  String type;
  final List<_OptionField> options;

  bool get needsOptions => SurveyQuestionType.needsOptions(type);

  void dispose() {
    controller.dispose();
    for (final option in options) {
      option.dispose();
    }
  }
}

class _EditCellGroupSurveyPageState extends State<EditCellGroupSurveyPage> {
  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final List<_QuestionField> _questions;
  late List<String> _recipientIds;
  late List<String> _postIds;
  DateTime? _due;
  late bool _share;
  late bool _shareWithMembers;
  late bool _allowResubmit;
  bool _ready = false;
  Object? _loadError;
  String? _formError;
  String _initialSignature = '';
  bool _allowPop = false;
  int _questionSalt = 0;
  Map<String, String> _postTitles = const {};

  bool get _isNew => widget.existing == null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _title = TextEditingController(text: existing?.title ?? '');
    _description = TextEditingController(text: existing?.description ?? '');
    _questions = [
      for (final question in existing?.questions ?? const <SurveyQuestion>[])
        _QuestionField(
          id: question.id,
          text: question.prompt,
          required: question.required,
          type: question.type,
          options: [
            for (final option in question.options)
              _OptionField(id: option.id, label: option.label),
          ],
        ),
    ];
    if (_questions.isEmpty) {
      _questions.add(_QuestionField(id: _newQuestionId(), text: ''));
    }
    for (final question in _questions) {
      if (question.needsOptions) _ensureChoiceOptions(question);
    }
    _recipientIds = existing?.recipientIds.toList() ?? [];
    _postIds = existing?.postIds.toList() ?? [];
    _due = existing?.dueDate;
    _share = existing?.shareReplies ?? false;
    _shareWithMembers = existing?.shareWithMembers ?? false;
    _allowResubmit = existing?.allowResubmit ?? false;
    _prepare();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  String _newQuestionId() {
    _questionSalt += 1;
    return 'q${DateTime.now().microsecondsSinceEpoch}_$_questionSalt';
  }

  String _newOptionId() {
    _questionSalt += 1;
    return 'o${DateTime.now().microsecondsSinceEpoch}_$_questionSalt';
  }

  void _ensureChoiceOptions(_QuestionField question) {
    while (question.options.length < SurveyRequest.minOptions) {
      question.options.add(_OptionField(id: _newOptionId(), label: ''));
    }
  }

  Future<void> _prepare() async {
    try {
      if (_isNew) {
        final cached = CellGroupRosterCache.rosterFor(widget.group.id);
        final roster = cached ??
            await CellGroupSupplementalDBManager(widget.group.id).fetchRoster();
        _recipientIds = defaultCellGroupSurveyRecipientIds(roster);
      }
      await _loadPostTitles();
      if (!mounted) return;
      setState(() {
        _ready = true;
        _initialSignature = _signature();
      });
    } catch (error, stack) {
      if (!mounted) return;
      setState(() => _loadError = LoadFailure.capture(error, stack));
    }
  }

  Future<void> _loadPostTitles() async {
    if (_postIds.isEmpty) {
      _postTitles = const {};
      return;
    }
    final heads =
        await EventHeadDBManager().fetchExistingHeadsFromList(_postIds);
    _postTitles = {for (final head in heads) head.id: head.title};
  }

  String _signature() {
    return [
      _title.text.trim(),
      _description.text.trim(),
      _questions
          .map((q) =>
              '${q.id}:${q.required}:${q.type}:${q.controller.text.trim()}:'
              '${q.options.map((o) => '${o.id}:${o.controller.text.trim()}').join(',')}')
          .join('|'),
      _recipientIds.join(','),
      _postIds.join(','),
      _due?.toIso8601String() ?? '',
      _share.toString(),
      _shareWithMembers.toString(),
      _allowResubmit.toString(),
    ].join('§');
  }

  bool get _isDirty => _ready && _signature() != _initialSignature;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final appContext = Provider.of<AppContext>(context, listen: false);
    final users = await lookupSurveyUsers(
      appContext: appContext,
      ids: _recipientIds,
    );
    if (!mounted) return;
    final authByUser = {
      for (final user in users.values) user.id: user.authID.trim(),
    };
    final draft = SurveyRequest(
      id: widget.existing?.id ?? '',
      cellGroupId: widget.group.id,
      title: _title.text,
      description: _description.text,
      questions: [
        for (final question in _questions)
          SurveyQuestion(
            id: question.id,
            prompt: question.controller.text,
            required: question.required,
            type: question.type,
            options: [
              for (final option in question.options)
                SurveyOption(
                  id: option.id,
                  label: option.controller.text,
                ),
            ],
          ),
      ],
      recipientIds: _recipientIds,
      recipientAuthIds: surveyRecipientAuthIds(
        recipientIds: _recipientIds,
        userById: (id) => users[id],
      ),
      postIds: _postIds,
      dueDate: _due,
      shareReplies: _share,
      shareWithMembers: _shareWithMembers,
      allowResubmit: _isNew ? false : _allowResubmit,
      unlockedAt: widget.existing?.unlockedAt,
      managerAuthIds: widget.group.leaderAuthIds.toList(),
      createdByUserId:
          widget.existing?.createdByUserId ?? appContext.currentUser.id,
      createdAt: widget.existing?.createdAt,
    );
    final problem = draft.validate();
    if (problem != null) {
      setState(() {
        _formError = problem == 'title'
            ? l10n.surveysNeedTitle
            : problem == 'required'
                ? l10n.surveysNeedRequiredQuestion
                : problem == 'options'
                    ? l10n.surveysNeedOptions
                    : l10n.surveysNeedQuestion;
      });
      return;
    }
    setState(() => _formError = null);
    var allowResubmit = _allowResubmit;
    var stampUnlock = false;
    if (!_isNew) {
      final unlock = await DialogManager.showConfirmationDialog(
        context: context,
        title: l10n.surveysUnlockPromptTitle,
        content: l10n.surveysUnlockPromptBody,
        confirmText: l10n.surveysUnlockPromptUnlock,
        cancelText: l10n.surveysUnlockPromptLeave,
      );
      if (!mounted) return;
      allowResubmit = unlock ? true : _allowResubmit;
      stampUnlock = allowResubmit && widget.existing?.allowResubmit != true;
    }
    draft.setAllowResubmit(allowResubmit);
    SurveySessionCache.bindViewer(
      authId: appContext.currentUser.authID,
      userId: appContext.currentUser.id,
    );
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.surveysSaving,
      errorTitle: l10n.surveysSaveFailed,
      action: () async {
        if (_isNew) {
          final stored = await _db.create(draft);
          SurveySessionCache.putSurvey(stored);
        } else {
          await _db.update(draft, stampUnlock: stampUnlock);
          SurveySessionCache.putSurvey(draft);
        }
      },
    );
    if (!ok || !mounted) return;
    _leave(true);
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.surveysDeleteConfirmTitle,
      content: l10n.surveysDeleteConfirmBody,
      confirmText: l10n.surveysDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.surveysDelete,
      action: () => _db.deleteSurvey(existing),
    );
    if (!ok || !mounted) return;
    SurveySessionCache.removeSurvey(existing.id);
    _leave(true);
  }

  Future<void> _pickPeople() async {
    final l10n = AppLocalizations.of(context)!;
    final appContext = Provider.of<AppContext>(context, listen: false);
    final isLeader = widget.group.isLeaderUser(appContext.currentUser.id) ||
        appContext.currentUser.isAreaAdmin;
    final result = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(
        builder: (_) => SelectUsersPage(
          selectedUIDs: _recipientIds,
          includeCurrentUser: true,
          includePlaceholders: true,
          title: l10n.surveysPeopleTitle,
          allowCreatePlaceholder: canCreatePlaceholderUser(
            actor: appContext.currentUser,
            isCellGroupLeader: isLeader,
          ),
          cellGroupIdForPlaceholderCreate: widget.group.id,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _recipientIds = result);
  }

  Future<void> _pickPosts() async {
    final result = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(
        builder: (_) => SelectSurveyPostsPage(selectedIds: _postIds),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _postIds = result);
    await _loadPostTitles();
    if (mounted) setState(() {});
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _due ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _due = DateTime(picked.year, picked.month, picked.day);
    });
  }

  void _leave(Object? result) {
    if (_allowPop) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(result);
    });
  }

  Future<void> _maybePop() async {
    if (_allowPop) return;
    if (!_isDirty) {
      _leave(null);
      return;
    }
    final discard = await DialogManager.discardChanges(context: context);
    if (!discard || !mounted) return;
    _leave(null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _maybePop();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
              title: Text(_isNew ? l10n.surveysNew : l10n.surveysEdit),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _maybePop,
              ),
            ),
            if (_loadError != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.surveysLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                  error: _loadError,
                  onRetry: () {
                    setState(() => _loadError = null);
                    _prepare();
                  },
                ),
              )
            else if (!_ready)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.surveysLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                ),
              )
            else
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InfoSectionCard(
                          icon: Icons.title,
                          title: l10n.surveysTitleLabel,
                          content: Column(
                            children: [
                              TextField(
                                controller: _title,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                maxLength: SurveyRequest.titleMaxLength,
                                decoration: _decoration(l10n.surveysTitleLabel),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _description,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                minLines: 2,
                                maxLines: 6,
                                maxLength: SurveyRequest.descriptionMaxLength,
                                decoration: _decoration(
                                  l10n.surveysDescriptionLabel,
                                  hint: l10n.surveysDescriptionHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        InfoSectionCard(
                          icon: Icons.quiz_outlined,
                          title: l10n.surveysQuestionsTitle,
                          content: Column(
                            children: [
                              for (var i = 0; i < _questions.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller:
                                                _questions[i].controller,
                                            textCapitalization:
                                                TextCapitalization.sentences,
                                            minLines: 2,
                                            maxLines: 5,
                                            maxLength:
                                                SurveyRequest.promptMaxLength,
                                            decoration: _decoration(
                                              l10n.surveysQuestionLabel,
                                              hint: l10n.surveysQuestionHint,
                                            ),
                                          ),
                                        ),
                                        if (_questions.length > 1)
                                          IconButton(
                                            tooltip: l10n.surveysRemoveQuestion,
                                            onPressed: () {
                                              final removed =
                                                  _questions.removeAt(i);
                                              setState(() {});
                                              WidgetsBinding.instance
                                                  .addPostFrameCallback(
                                                (_) => removed.dispose(),
                                              );
                                            },
                                            icon: const Icon(Icons.close),
                                          ),
                                      ],
                                    ),
                                    Material(
                                      type: MaterialType.transparency,
                                      child: SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          _questions[i].required
                                              ? l10n.surveysQuestionRequired
                                              : l10n.surveysQuestionOptional,
                                        ),
                                        value: _questions[i].required,
                                        onChanged: (value) => setState(
                                          () => _questions[i].required = value,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    DropdownButtonFormField<String>(
                                      key: ValueKey(
                                        '${_questions[i].id}-${_questions[i].type}',
                                      ),
                                      initialValue: _questions[i].type,
                                      decoration: _decoration(
                                        l10n.surveysQuestionTypeLabel,
                                      ),
                                      items: [
                                        for (final type
                                            in SurveyQuestionType.all)
                                          DropdownMenuItem(
                                            value: type,
                                            child: Text(
                                              _typeLabel(l10n, type),
                                            ),
                                          ),
                                      ],
                                      onChanged: (value) {
                                        if (value == null) return;
                                        setState(() {
                                          _questions[i].type = value;
                                          if (_questions[i].needsOptions) {
                                            _ensureChoiceOptions(
                                              _questions[i],
                                            );
                                          }
                                        });
                                      },
                                    ),
                                    if (_questions[i].needsOptions) ...[
                                      const SizedBox(height: 8),
                                      for (var optionIndex = 0;
                                          optionIndex <
                                              _questions[i].options.length;
                                          optionIndex++)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: TextField(
                                                  controller: _questions[i]
                                                      .options[optionIndex]
                                                      .controller,
                                                  textCapitalization:
                                                      TextCapitalization
                                                          .sentences,
                                                  maxLength: SurveyRequest
                                                      .optionMaxLength,
                                                  decoration: _decoration(
                                                    l10n.surveysOptionLabel,
                                                    hint:
                                                        l10n.surveysOptionHint,
                                                  ),
                                                ),
                                              ),
                                              if (_questions[i].options.length >
                                                  SurveyRequest.minOptions)
                                                IconButton(
                                                  tooltip:
                                                      l10n.surveysRemoveOption,
                                                  onPressed: () {
                                                    final removed =
                                                        _questions[i]
                                                            .options
                                                            .removeAt(
                                                              optionIndex,
                                                            );
                                                    setState(() {});
                                                    WidgetsBinding.instance
                                                        .addPostFrameCallback(
                                                      (_) => removed.dispose(),
                                                    );
                                                  },
                                                  icon: const Icon(Icons.close),
                                                ),
                                            ],
                                          ),
                                        ),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: TextButton.icon(
                                          onPressed: _questions[i]
                                                      .options
                                                      .length >=
                                                  SurveyRequest.maxOptions
                                              ? null
                                              : () {
                                                  setState(() {
                                                    _questions[i].options.add(
                                                          _OptionField(
                                                            id: _newOptionId(),
                                                            label: '',
                                                          ),
                                                        );
                                                  });
                                                },
                                          icon: const Icon(Icons.add),
                                          label: Text(l10n.surveysAddOption),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: _questions.length >=
                                          SurveyRequest.maxQuestions
                                      ? null
                                      : () {
                                          setState(() {
                                            _questions.add(
                                              _QuestionField(
                                                id: _newQuestionId(),
                                                text: '',
                                              ),
                                            );
                                          });
                                        },
                                  icon: const Icon(Icons.add),
                                  label: Text(l10n.surveysAddQuestion),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        InfoSectionCard(
                          icon: Icons.people_outline,
                          title: l10n.surveysPeopleTitle,
                          subtitle:
                              l10n.surveysPeopleCount(_recipientIds.length),
                          content: Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: _pickPeople,
                              icon: const Icon(Icons.group_outlined),
                              label: Text(l10n.surveysChangePeople),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        InfoSectionCard(
                          icon: Icons.article_outlined,
                          title: l10n.surveysPostsTitle,
                          subtitle: l10n.surveysPostsHint,
                          content: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_postIds.isEmpty)
                                Text(
                                  l10n.surveysNoPosts,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                )
                              else
                                for (final id in _postIds)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _postTitles[id]
                                                        ?.trim()
                                                        .isNotEmpty ==
                                                    true
                                                ? _postTitles[id]!
                                                : l10n.surveysNoPosts,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: l10n.surveysRemovePost,
                                          onPressed: () => setState(
                                            () => _postIds.remove(id),
                                          ),
                                          icon: const Icon(Icons.close),
                                        ),
                                      ],
                                    ),
                                  ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: _pickPosts,
                                  icon: const Icon(Icons.playlist_add_outlined),
                                  label: Text(l10n.surveysChoosePosts),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        InfoSectionCard(
                          icon: Icons.event_outlined,
                          title: l10n.surveysDueTitle,
                          subtitle: l10n.surveysDueLate,
                          content: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _due == null
                                    ? l10n.surveysDueNone
                                    : DateFormat.yMMMMd().format(_due!),
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton.icon(
                                    onPressed: _pickDue,
                                    icon: const Icon(
                                        Icons.calendar_today_outlined),
                                    label: Text(l10n.surveysChooseDate),
                                  ),
                                  if (_due != null)
                                    TextButton(
                                      onPressed: () =>
                                          setState(() => _due = null),
                                      child: Text(l10n.surveysClearDate),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        InfoSectionCard(
                          icon: Icons.visibility_outlined,
                          title: l10n.surveysShareTitle,
                          subtitle: _share
                              ? l10n.surveysShareOnDetail
                              : l10n.surveysShareOffDetail,
                          content: Switch(
                            value: _share,
                            onChanged: (value) =>
                                setState(() => _share = value),
                          ),
                        ),
                        const SizedBox(height: 12),
                        InfoSectionCard(
                          icon: Icons.groups_outlined,
                          title: l10n.surveysShareWithMembersTitle,
                          subtitle: _shareWithMembers
                              ? l10n.surveysShareWithMembersOnDetail
                              : l10n.surveysShareWithMembersOffDetail,
                          content: Switch(
                            value: _shareWithMembers,
                            onChanged: (value) =>
                                setState(() => _shareWithMembers = value),
                          ),
                        ),
                        if (!_isNew) ...[
                          const SizedBox(height: 12),
                          InfoSectionCard(
                            icon: Icons.lock_open_outlined,
                            title: l10n.surveysAllowResubmitTitle,
                            subtitle: _allowResubmit
                                ? l10n.surveysAllowResubmitOnDetail
                                : l10n.surveysAllowResubmitOffDetail,
                            content: Switch(
                              value: _allowResubmit,
                              onChanged: (value) =>
                                  setState(() => _allowResubmit = value),
                            ),
                          ),
                        ],
                        if (_formError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _formError!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _save,
                          child: Text(l10n.surveysSave),
                        ),
                        if (!_isNew) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _delete,
                            child: Text(l10n.surveysDelete),
                          ),
                        ],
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

  String _typeLabel(AppLocalizations l10n, String type) {
    switch (type) {
      case SurveyQuestionType.longText:
        return l10n.surveysTypeLongText;
      case SurveyQuestionType.singleChoice:
        return l10n.surveysTypeSingleChoice;
      case SurveyQuestionType.multiChoice:
        return l10n.surveysTypeMultiChoice;
      case SurveyQuestionType.ranking:
        return l10n.surveysTypeRanking;
      default:
        return l10n.surveysTypeShortText;
    }
  }

  InputDecoration _decoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      alignLabelWithHint: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );
  }
}
