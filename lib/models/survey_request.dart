import 'dart:collection';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'info/info_parsing.dart';

/// Where a [SurveyRequest] was started. Slice 1 writes [cellGroup] only.
class SurveyOrigin {
  static const String cellGroup = 'cellGroup';
  static const String post = 'post';
}

/// How a respondent answers one [SurveyQuestion]. Missing reads as [shortText].
class SurveyQuestionType {
  static const String shortText = 'shortText';
  static const String longText = 'longText';
  static const String singleChoice = 'singleChoice';
  static const String multiChoice = 'multiChoice';
  static const String ranking = 'ranking';

  static const List<String> all = [
    shortText,
    longText,
    singleChoice,
    multiChoice,
    ranking,
  ];

  static String parse(final dynamic raw) {
    final value = raw is String ? raw.trim() : '';
    if (all.contains(value)) return value;
    return shortText;
  }

  static bool isText(final String type) =>
      type == shortText || type == longText;

  static bool isChoice(final String type) =>
      type == singleChoice || type == multiChoice;

  static bool needsOptions(final String type) =>
      isChoice(type) || type == ranking;
}

/// One author-written choice or ranking row.
class SurveyOption {
  SurveyOption({
    required String id,
    required String label,
  }) {
    _id = id.trim();
    _label = SurveyRequest.clampText(label, SurveyRequest.optionMaxLength);
  }

  SurveyOption.fromMap(final Map<String, dynamic> data)
      : _id = (data['Id'] as String? ?? '').trim(),
        _label = SurveyRequest.clampText(
          data['Label'] as String? ?? '',
          SurveyRequest.optionMaxLength,
        );

  late final String _id;
  late final String _label;

  String get id => _id;
  String get label => _label;

  Map<String, dynamic> toJson() => {
        'Id': _id,
        'Label': _label,
      };
}

/// One question copied onto a survey at save time.
class SurveyQuestion {
  SurveyQuestion({
    required String id,
    required String prompt,
    bool required = true,
    String type = SurveyQuestionType.shortText,
    List<SurveyOption> options = const [],
  }) {
    _id = id.trim();
    _prompt = SurveyRequest.clampText(prompt, SurveyRequest.promptMaxLength);
    _required = required;
    _type = SurveyQuestionType.parse(type);
    _options = SurveyQuestionType.needsOptions(_type)
        ? _copyOptions(options)
        : const [];
  }

  SurveyQuestion.fromMap(final Map<String, dynamic> data)
      : _id = (data['Id'] as String? ?? '').trim(),
        _prompt = SurveyRequest.clampText(
          data['Prompt'] as String? ?? '',
          SurveyRequest.promptMaxLength,
        ),
        _required = data['Required'] != false,
        _type = SurveyQuestionType.parse(data['Type']) {
    _options = SurveyQuestionType.needsOptions(_type)
        ? _optionsFrom(data['Options'])
        : const [];
  }

  late final String _id;
  late final String _prompt;
  late final bool _required;
  late final String _type;
  late final List<SurveyOption> _options;

  String get id => _id;
  String get prompt => _prompt;
  bool get required => _required;
  String get type => _type;
  List<SurveyOption> get options => UnmodifiableListView(_options);

  bool get isShortText => _type == SurveyQuestionType.shortText;
  bool get isLongText => _type == SurveyQuestionType.longText;
  bool get isSingleChoice => _type == SurveyQuestionType.singleChoice;
  bool get isMultiChoice => _type == SurveyQuestionType.multiChoice;
  bool get isRanking => _type == SurveyQuestionType.ranking;
  bool get needsOptions => SurveyQuestionType.needsOptions(_type);

  /// True when a choice or ranking question cannot be saved.
  bool get optionsInvalid {
    if (!needsOptions) return false;
    if (_options.length < SurveyRequest.minOptions ||
        _options.length > SurveyRequest.maxOptions) {
      return true;
    }
    return _options.any((option) => option.label.isEmpty);
  }

  String? labelFor(final String optionId) {
    for (final option in _options) {
      if (option.id == optionId) return option.label;
    }
    return null;
  }

  List<String> get optionIds => [for (final option in _options) option.id];

  Map<String, dynamic> toJson() => {
        'Id': _id,
        'Prompt': _prompt,
        'Required': _required,
        'Type': _type,
        if (needsOptions)
          'Options': _options.map((option) => option.toJson()).toList(),
      };

  static List<SurveyOption> _copyOptions(final List<SurveyOption> raw) {
    final options = <SurveyOption>[];
    final seen = <String>{};
    for (final option in raw) {
      if (option.id.isEmpty || !seen.add(option.id)) continue;
      options.add(option);
      if (options.length >= SurveyRequest.maxOptions) break;
    }
    return options;
  }

  static List<SurveyOption> _optionsFrom(final dynamic raw) {
    if (raw is! List) return <SurveyOption>[];
    final options = <SurveyOption>[];
    final seen = <String>{};
    for (final entry in raw) {
      if (entry is! Map) continue;
      final option = SurveyOption.fromMap(Map<String, dynamic>.from(entry));
      if (option.id.isEmpty || !seen.add(option.id)) continue;
      options.add(option);
      if (options.length >= SurveyRequest.maxOptions) break;
    }
    return options;
  }
}

/// One answer on a person's response. Blank text is allowed.
class SurveyAnswer {
  SurveyAnswer({
    required String questionId,
    String text = '',
    String type = SurveyQuestionType.shortText,
    List<dynamic> quill = const [],
    List<String> optionIds = const [],
  }) {
    _questionId = questionId.trim();
    _type = SurveyQuestionType.parse(type);
    _text = _type == SurveyQuestionType.shortText
        ? SurveyRequest.clampText(text, SurveyRequest.answerMaxLength)
        : text;
    _quill = _type == SurveyQuestionType.longText
        ? _copyQuill(quill.isNotEmpty ? quill : _quillFromText(text))
        : const [];
    _optionIds = SurveyQuestionType.needsOptions(_type)
        ? SurveyRequest.idList(optionIds, SurveyRequest.maxOptions)
        : const [];
  }

  SurveyAnswer.fromMap(final Map<String, dynamic> data)
      : _questionId = (data['QuestionId'] as String? ?? '').trim() {
    final inferred = _inferType(data);
    _type = inferred;
    final rawText = data['Text'];
    if (inferred == SurveyQuestionType.longText) {
      _quill = rawText is List
          ? _copyQuill(rawText)
          : _quillFromText(rawText as String? ?? '');
      _text = '';
      _optionIds = const [];
    } else if (SurveyQuestionType.needsOptions(inferred)) {
      _text = '';
      _quill = const [];
      _optionIds = SurveyRequest.idList(
        data['OptionIds'],
        SurveyRequest.maxOptions,
      );
    } else {
      _text = SurveyRequest.clampText(
        rawText is String ? rawText : '',
        SurveyRequest.answerMaxLength,
      );
      _quill = const [];
      _optionIds = const [];
    }
  }

  late final String _questionId;
  late final String _type;
  late final String _text;
  late final List<dynamic> _quill;
  late final List<String> _optionIds;

  String get questionId => _questionId;
  String get type => _type;
  String get text => _text;
  List<dynamic> get quill => UnmodifiableListView(_quill);
  List<String> get optionIds => UnmodifiableListView(_optionIds);

  /// Plain text for a short answer, or the Quill body's readable text.
  String get plainText {
    if (_type == SurveyQuestionType.longText) {
      return SurveyRequest.quillPlainText(_quill);
    }
    return _text;
  }

  Map<String, dynamic> toJson() {
    return {
      'QuestionId': _questionId,
      'Type': _type,
      if (_type == SurveyQuestionType.shortText) 'Text': _text,
      if (_type == SurveyQuestionType.longText) 'Text': _copyQuill(_quill),
      if (SurveyQuestionType.needsOptions(_type)) 'OptionIds': _optionIds,
    };
  }

  static String _inferType(final Map<String, dynamic> data) {
    final stored = data['Type'];
    if (stored is String && stored.trim().isNotEmpty) {
      return SurveyQuestionType.parse(stored);
    }
    if (data['Text'] is List) return SurveyQuestionType.longText;
    final optionIds = data['OptionIds'];
    if (optionIds is List && optionIds.isNotEmpty) {
      return SurveyQuestionType.multiChoice;
    }
    return SurveyQuestionType.shortText;
  }

  static List<dynamic> _copyQuill(final List<dynamic> raw) {
    return [
      for (final op in raw)
        if (op is Map) Map<String, dynamic>.from(op) else op,
    ];
  }

  static List<dynamic> _quillFromText(final String text) {
    return SurveyRequest.quillFromPlain(text);
  }
}

/// A named follow-up stored in `survey_requests/{id}`.
///
/// Replies are not on this document. They live under `responses/{userId}`.
/// Who has started or submitted is `progress/{userId}` so a reader can see
/// the checklist without opening answer text.
class SurveyRequest {
  SurveyRequest({
    required String id,
    String origin = SurveyOrigin.cellGroup,
    required String cellGroupId,
    required String title,
    String description = '',
    List<SurveyQuestion> questions = const [],
    List<String> recipientIds = const [],
    List<String> recipientAuthIds = const [],
    List<String> postIds = const [],
    DateTime? dueDate,
    bool shareReplies = false,
    bool shareWithMembers = false,
    bool allowResubmit = false,
    DateTime? unlockedAt,
    List<String> managerAuthIds = const [],
    String createdByUserId = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    _id = id;
    _origin = origin == SurveyOrigin.post
        ? SurveyOrigin.post
        : SurveyOrigin.cellGroup;
    _cellGroupId = cellGroupId.trim();
    _title = clampText(title, titleMaxLength);
    _description = clampText(description, descriptionMaxLength);
    _questions = _copyQuestions(questions);
    _recipientIds = idList(recipientIds, maxRecipients);
    _recipientAuthIds = idList(recipientAuthIds, maxRecipients);
    _postIds = idList(postIds, maxPosts);
    _dueDate = dueDate;
    _shareReplies = shareReplies;
    _shareWithMembers = shareWithMembers;
    _allowResubmit = allowResubmit;
    _unlockedAt = unlockedAt;
    _managerAuthIds = idList(managerAuthIds, maxManagers);
    _createdByUserId = createdByUserId.trim();
    _createdAt = createdAt;
    _updatedAt = updatedAt;
  }

  SurveyRequest.fromMap(final String id, final Map<String, dynamic> data) {
    _id = id;
    final origin = (data['Origin'] as String?)?.trim() ?? '';
    _origin = origin == SurveyOrigin.post
        ? SurveyOrigin.post
        : SurveyOrigin.cellGroup;
    _cellGroupId = (data['CellGroupId'] as String? ?? '').trim();
    _title = clampText(data['Title'] as String? ?? '', titleMaxLength);
    _description =
        clampText(data['Description'] as String? ?? '', descriptionMaxLength);
    _questions = _questionsFrom(data['Questions']);
    _recipientIds = idList(data['RecipientIds'], maxRecipients);
    _recipientAuthIds = idList(data['RecipientAuthIds'], maxRecipients);
    _postIds = idList(data['PostIds'], maxPosts);
    _dueDate = _parseDateTime(data['DueDate']);
    _shareReplies = data['ShareReplies'] == true;
    _shareWithMembers = data['ShareWithMembers'] == true;
    _allowResubmit = data['AllowResubmit'] == true;
    _unlockedAt = _parseDateTime(data['UnlockedAt']);
    _managerAuthIds = idList(data['ManagerAuthIds'], maxManagers);
    _createdByUserId = (data['CreatedByUserId'] as String? ?? '').trim();
    _createdAt = _parseDateTime(data['CreatedAt']);
    _updatedAt = _parseDateTime(data['UpdatedAt']);
  }

  static const int titleMaxLength = 120;
  static const int descriptionMaxLength = 2000;
  static const int promptMaxLength = 500;
  static const int answerMaxLength = 4000;
  static const int optionMaxLength = 120;
  static const int maxQuestions = 20;
  static const int minOptions = 2;
  static const int maxOptions = 12;
  static const int maxRecipients = 300;
  static const int maxPosts = 12;
  static const int maxManagers = 40;

  late final String _id;
  late String _origin;
  late String _cellGroupId;
  late String _title;
  late String _description;
  late List<SurveyQuestion> _questions;
  late List<String> _recipientIds;
  late List<String> _recipientAuthIds;
  late List<String> _postIds;
  DateTime? _dueDate;
  late bool _shareReplies;
  late bool _shareWithMembers;
  late bool _allowResubmit;
  DateTime? _unlockedAt;
  late List<String> _managerAuthIds;
  late String _createdByUserId;
  DateTime? _createdAt;
  DateTime? _updatedAt;

  static String clampText(final String raw, final int max) {
    final trimmed = raw.trim();
    if (trimmed.length <= max) return trimmed;
    return trimmed.substring(0, max);
  }

  static List<String> idList(final dynamic raw, final int max) {
    final source = raw is List ? raw : const [];
    final ids = <String>[];
    final seen = <String>{};
    for (final entry in source) {
      final id = entry.toString().trim();
      if (id.isEmpty || !seen.add(id)) continue;
      ids.add(id);
      if (ids.length >= max) break;
    }
    return ids;
  }

  static List<SurveyQuestion> _copyQuestions(final List<SurveyQuestion> raw) {
    final questions = <SurveyQuestion>[];
    final seen = <String>{};
    for (final question in raw) {
      if (question.id.isEmpty || !seen.add(question.id)) continue;
      questions.add(question);
      if (questions.length >= maxQuestions) break;
    }
    return questions;
  }

  static List<SurveyQuestion> _questionsFrom(final dynamic raw) {
    if (raw is! List) return <SurveyQuestion>[];
    final questions = <SurveyQuestion>[];
    final seen = <String>{};
    for (final entry in raw) {
      if (entry is! Map) continue;
      final question = SurveyQuestion.fromMap(Map<String, dynamic>.from(entry));
      if (question.id.isEmpty || !seen.add(question.id)) continue;
      questions.add(question);
      if (questions.length >= maxQuestions) break;
    }
    return questions;
  }

  static DateTime? _parseDateTime(final dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    return null;
  }

  /// True when [now] is on a calendar day after [due]. A null due never passes.
  static bool dueDateHasPassed(final DateTime? due, final DateTime now) {
    if (due == null) return false;
    final dueDay = DateTime(due.year, due.month, due.day);
    final today = DateTime(now.year, now.month, now.day);
    return today.isAfter(dueDay);
  }

  static List<dynamic> quillFromPlain(final String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return InfoParsing.defaultBody();
    final insert = trimmed.endsWith('\n') ? trimmed : '$trimmed\n';
    return <dynamic>[
      <String, dynamic>{'insert': insert},
    ];
  }

  static String quillPlainText(final List<dynamic> body) {
    final buffer = StringBuffer();
    for (final op in body) {
      if (op is Map && op['insert'] is String) {
        buffer.write(op['insert'] as String);
      }
    }
    return buffer.toString().trim();
  }

  static bool sameTextFamily(final String a, final String b) =>
      SurveyQuestionType.isText(a) && SurveyQuestionType.isText(b);

  static bool sameChoiceFamily(final String a, final String b) =>
      SurveyQuestionType.isChoice(a) && SurveyQuestionType.isChoice(b);

  /// Keep, convert, or clear [stored] so it matches [question].
  static SurveyAnswer adaptAnswer({
    required SurveyQuestion question,
    SurveyAnswer? stored,
  }) {
    final answer =
        stored ?? SurveyAnswer(questionId: question.id, type: question.type);
    if (answer.questionId != question.id && stored != null) {
      return adaptAnswer(
        question: question,
        stored: SurveyAnswer(
          questionId: question.id,
          type: answer.type,
          text: answer.text,
          quill: answer.quill.toList(),
          optionIds: answer.optionIds.toList(),
        ),
      );
    }

    if (sameTextFamily(answer.type, question.type)) {
      if (question.isLongText) {
        final quill = answer.type == SurveyQuestionType.longText
            ? answer.quill.toList()
            : quillFromPlain(answer.text);
        return SurveyAnswer(
          questionId: question.id,
          type: question.type,
          quill: quill,
        );
      }
      final text = answer.type == SurveyQuestionType.longText
          ? quillPlainText(answer.quill.toList())
          : answer.text;
      return SurveyAnswer(
        questionId: question.id,
        type: question.type,
        text: text,
      );
    }

    if (sameChoiceFamily(answer.type, question.type)) {
      return SurveyAnswer(
        questionId: question.id,
        type: question.type,
        optionIds: _choiceIdsFor(question, answer.optionIds),
      );
    }

    if (question.isRanking && answer.type == SurveyQuestionType.ranking) {
      return SurveyAnswer(
        questionId: question.id,
        type: question.type,
        optionIds: _rankingIdsFor(question, answer.optionIds),
      );
    }

    if (question.isRanking) {
      return SurveyAnswer(
        questionId: question.id,
        type: question.type,
        optionIds: question.optionIds,
      );
    }

    return SurveyAnswer(questionId: question.id, type: question.type);
  }

  static List<String> _choiceIdsFor(
    final SurveyQuestion question,
    final List<String> stored,
  ) {
    final allowed = question.optionIds.toSet();
    final kept = [
      for (final id in stored)
        if (allowed.contains(id)) id,
    ];
    if (question.isSingleChoice && kept.length > 1) {
      return [kept.first];
    }
    return kept;
  }

  static List<String> _rankingIdsFor(
    final SurveyQuestion question,
    final List<String> stored,
  ) {
    final allowed = question.optionIds;
    final allowedSet = allowed.toSet();
    final kept = <String>[];
    final seen = <String>{};
    for (final id in stored) {
      if (!allowedSet.contains(id) || !seen.add(id)) continue;
      kept.add(id);
    }
    for (final id in allowed) {
      if (seen.add(id)) kept.add(id);
    }
    return kept;
  }

  /// True when [answer] counts as filled for [question].
  static bool answerIsFilled(
    final SurveyQuestion question,
    final SurveyAnswer answer,
  ) {
    final adapted = adaptAnswer(question: question, stored: answer);
    if (question.isShortText) return adapted.text.trim().isNotEmpty;
    if (question.isLongText) {
      return !InfoParsing.isEmptyBody(adapted.quill.toList());
    }
    if (question.isRanking) {
      return adapted.optionIds.length == question.options.length &&
          question.options.isNotEmpty;
    }
    return adapted.optionIds.isNotEmpty;
  }

  /// `'title'`, `'questions'`, `'options'`, or `'required'` when the request cannot be saved.
  String? validate() {
    if (_title.isEmpty) return 'title';
    if (_questions.isEmpty) return 'questions';
    if (_questions.any((question) => question.prompt.isEmpty)) {
      return 'questions';
    }
    if (_questions.any((question) => question.optionsInvalid)) {
      return 'options';
    }
    if (_questions.every((question) => !question.required)) {
      return 'required';
    }
    if (_origin != SurveyOrigin.cellGroup) return 'origin';
    if (_cellGroupId.isEmpty) return 'cellGroup';
    return null;
  }

  /// Questions with no filled answer, in survey order.
  List<SurveyQuestion> questionsMissingAnswers(
    final List<SurveyAnswer> answers,
  ) {
    return _questionsMissing(answers, requiredOnly: false);
  }

  /// Required questions with no filled answer, in survey order.
  List<SurveyQuestion> questionsMissingRequiredAnswers(
    final List<SurveyAnswer> answers,
  ) {
    return _questionsMissing(answers, requiredOnly: true);
  }

  /// Optional questions with no filled answer, in survey order.
  List<SurveyQuestion> questionsMissingOptionalAnswers(
    final List<SurveyAnswer> answers,
  ) {
    final byId = _answersById(answers);
    return _questions
        .where((question) =>
            !question.required &&
            !answerIsFilled(
              question,
              byId[question.id] ??
                  SurveyAnswer(questionId: question.id, type: question.type),
            ))
        .toList(growable: false);
  }

  List<SurveyQuestion> _questionsMissing(
    final List<SurveyAnswer> answers, {
    required bool requiredOnly,
  }) {
    final byId = _answersById(answers);
    return _questions
        .where((question) =>
            (!requiredOnly || question.required) &&
            !answerIsFilled(
              question,
              byId[question.id] ??
                  SurveyAnswer(questionId: question.id, type: question.type),
            ))
        .toList(growable: false);
  }

  static Map<String, SurveyAnswer> _answersById(
    final List<SurveyAnswer> answers,
  ) {
    return {
      for (final answer in answers) answer.questionId: answer,
    };
  }

  /// True when this submit still counts after an unlock.
  ///
  /// A missing [AllowResubmit] keeps today’s lock. While unlocked, a submit
  /// from before [UnlockedAt] needs another submit.
  bool submissionIsCurrent(final DateTime? submittedAt) {
    if (submittedAt == null) return false;
    if (!_allowResubmit) return true;
    final unlocked = _unlockedAt;
    if (unlocked == null) return false;
    return !submittedAt.isBefore(unlocked);
  }

  bool progressNeedsAnswer(final SurveyProgress? progress) =>
      !submissionIsCurrent(progress?.submittedAt);

  /// One adapted answer per current question, including blanks.
  List<SurveyAnswer> answersAligned(final List<SurveyAnswer> answers) {
    final byId = _answersById(answers);
    return [
      for (final question in _questions)
        adaptAnswer(question: question, stored: byId[question.id]),
    ];
  }

  /// Short-text helper used by older call sites and tests.
  List<SurveyAnswer> answersAlignedFromText(
    final Map<String, String> textByQuestionId,
  ) {
    return answersAligned([
      for (final question in _questions)
        SurveyAnswer(
          questionId: question.id,
          type: question.type,
          text: textByQuestionId[question.id] ?? '',
        ),
    ]);
  }

  Map<String, dynamic> toJson() {
    return {
      'Origin': _origin,
      'CellGroupId': _cellGroupId,
      'Title': _title,
      'Description': _description,
      'Questions': _questions.map((question) => question.toJson()).toList(),
      'RecipientIds': _recipientIds,
      'RecipientAuthIds': _recipientAuthIds,
      'PostIds': _postIds,
      if (_dueDate != null) 'DueDate': Timestamp.fromDate(_dueDate!),
      'ShareReplies': _shareReplies,
      'ShareWithMembers': _shareWithMembers,
      'AllowResubmit': _allowResubmit,
      if (_unlockedAt != null) 'UnlockedAt': Timestamp.fromDate(_unlockedAt!),
      'ManagerAuthIds': _managerAuthIds,
      'CreatedByUserId': _createdByUserId,
      if (_createdAt != null) 'CreatedAt': Timestamp.fromDate(_createdAt!),
      if (_updatedAt != null) 'UpdatedAt': Timestamp.fromDate(_updatedAt!),
    };
  }

  String get id => _id;
  String get origin => _origin;
  String get cellGroupId => _cellGroupId;
  String get title => _title;
  String get description => _description;
  List<SurveyQuestion> get questions => UnmodifiableListView(_questions);
  List<String> get recipientIds => UnmodifiableListView(_recipientIds);
  List<String> get recipientAuthIds => UnmodifiableListView(_recipientAuthIds);
  List<String> get postIds => UnmodifiableListView(_postIds);
  DateTime? get dueDate => _dueDate;
  bool get shareReplies => _shareReplies;
  bool get shareWithMembers => _shareWithMembers;
  bool get allowResubmit => _allowResubmit;
  DateTime? get unlockedAt => _unlockedAt;
  List<String> get managerAuthIds => UnmodifiableListView(_managerAuthIds);
  String get createdByUserId => _createdByUserId;
  DateTime? get createdAt => _createdAt;
  DateTime? get updatedAt => _updatedAt;

  bool get isCellGroupOrigin => _origin == SurveyOrigin.cellGroup;

  void setTitle(final String value) =>
      _title = clampText(value, titleMaxLength);

  void setDescription(final String value) =>
      _description = clampText(value, descriptionMaxLength);

  void setQuestions(final List<SurveyQuestion> value) =>
      _questions = _copyQuestions(value);

  void setRecipientIds(final List<String> value) =>
      _recipientIds = idList(value, maxRecipients);

  void setRecipientAuthIds(final List<String> value) =>
      _recipientAuthIds = idList(value, maxRecipients);

  void setPostIds(final List<String> value) =>
      _postIds = idList(value, maxPosts);

  void setDueDate(final DateTime? value) => _dueDate = value;

  void setShareReplies(final bool value) => _shareReplies = value;

  void setShareWithMembers(final bool value) => _shareWithMembers = value;

  void setAllowResubmit(final bool value) => _allowResubmit = value;

  void setUnlockedAt(final DateTime? value) => _unlockedAt = value;

  void setManagerAuthIds(final List<String> value) =>
      _managerAuthIds = idList(value, maxManagers);
}

/// Private answers for one recipient: `survey_requests/{id}/responses/{userId}`.
class SurveyResponse {
  SurveyResponse({
    required String userId,
    List<SurveyAnswer> answers = const [],
    DateTime? submittedAt,
    DateTime? updatedAt,
  }) {
    _userId = userId.trim();
    _answers = List<SurveyAnswer>.from(answers);
    _submittedAt = submittedAt;
    _updatedAt = updatedAt;
  }

  SurveyResponse.fromMap(final String userId, final Map<String, dynamic> data)
      : _userId = userId.trim(),
        _answers = _answersFrom(data['Answers']),
        _submittedAt = SurveyRequest._parseDateTime(data['SubmittedAt']),
        _updatedAt = SurveyRequest._parseDateTime(data['UpdatedAt']);

  late final String _userId;
  late final List<SurveyAnswer> _answers;
  DateTime? _submittedAt;
  DateTime? _updatedAt;

  static List<SurveyAnswer> _answersFrom(final dynamic raw) {
    if (raw is! List) return <SurveyAnswer>[];
    final answers = <SurveyAnswer>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final answer = SurveyAnswer.fromMap(Map<String, dynamic>.from(entry));
      if (answer.questionId.isEmpty) continue;
      answers.add(answer);
      if (answers.length >= SurveyRequest.maxQuestions) break;
    }
    return answers;
  }

  Map<String, dynamic> toJson() {
    return {
      'Answers': _answers.map((answer) => answer.toJson()).toList(),
      if (_submittedAt != null)
        'SubmittedAt': Timestamp.fromDate(_submittedAt!),
      if (_updatedAt != null) 'UpdatedAt': Timestamp.fromDate(_updatedAt!),
    };
  }

  String get userId => _userId;
  List<SurveyAnswer> get answers => UnmodifiableListView(_answers);
  DateTime? get submittedAt => _submittedAt;
  DateTime? get updatedAt => _updatedAt;
  bool get isSubmitted => _submittedAt != null;

  SurveyAnswer? answerFor(final String questionId) {
    for (final answer in _answers) {
      if (answer.questionId == questionId) return answer;
    }
    return null;
  }

  String textFor(final String questionId) {
    return answerFor(questionId)?.plainText ?? '';
  }
}

/// Checklist row without answer text: `survey_requests/{id}/progress/{userId}`.
class SurveyProgress {
  SurveyProgress({
    required String userId,
    DateTime? submittedAt,
    DateTime? updatedAt,
  }) {
    _userId = userId.trim();
    _submittedAt = submittedAt;
    _updatedAt = updatedAt;
  }

  SurveyProgress.fromMap(final String userId, final Map<String, dynamic> data)
      : _userId = userId.trim(),
        _submittedAt = SurveyRequest._parseDateTime(data['SubmittedAt']),
        _updatedAt = SurveyRequest._parseDateTime(data['UpdatedAt']);

  late final String _userId;
  DateTime? _submittedAt;
  DateTime? _updatedAt;

  String get userId => _userId;
  DateTime? get submittedAt => _submittedAt;
  DateTime? get updatedAt => _updatedAt;
  bool get isSubmitted => _submittedAt != null;
  bool get hasStarted => _updatedAt != null || _submittedAt != null;
}

/// Newest update first. Missing timestamps sort after dated rows, then by title.
int compareSurveyRequests(final SurveyRequest a, final SurveyRequest b) {
  final aTime = a.updatedAt ?? a.createdAt;
  final bTime = b.updatedAt ?? b.createdAt;
  if (aTime != null && bTime != null) {
    final byTime = bTime.compareTo(aTime);
    if (byTime != 0) return byTime;
  } else if (aTime != null) {
    return -1;
  } else if (bTime != null) {
    return 1;
  }
  return a.title.toLowerCase().compareTo(b.title.toLowerCase());
}
