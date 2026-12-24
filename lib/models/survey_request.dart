import 'dart:collection';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Where a [SurveyRequest] was started. Slice 1 writes [cellGroup] only.
class SurveyOrigin {
  static const String cellGroup = 'cellGroup';
  static const String post = 'post';
}

/// One written question copied onto a survey at save time.
class SurveyQuestion {
  SurveyQuestion({
    required String id,
    required String prompt,
    bool required = true,
  }) {
    _id = id.trim();
    _prompt = SurveyRequest.clampText(prompt, SurveyRequest.promptMaxLength);
    _required = required;
  }

  SurveyQuestion.fromMap(final Map<String, dynamic> data)
      : _id = (data['Id'] as String? ?? '').trim(),
        _prompt = SurveyRequest.clampText(
          data['Prompt'] as String? ?? '',
          SurveyRequest.promptMaxLength,
        ),
        _required = data['Required'] != false;

  late final String _id;
  late final String _prompt;
  late final bool _required;

  String get id => _id;
  String get prompt => _prompt;
  bool get required => _required;

  Map<String, dynamic> toJson() => {
        'Id': _id,
        'Prompt': _prompt,
        'Required': _required,
      };
}

/// One answer on a person's response. Blank text is allowed.
class SurveyAnswer {
  SurveyAnswer({
    required String questionId,
    String text = '',
  }) {
    _questionId = questionId.trim();
    _text = SurveyRequest.clampText(text, SurveyRequest.answerMaxLength);
  }

  SurveyAnswer.fromMap(final Map<String, dynamic> data)
      : _questionId = (data['QuestionId'] as String? ?? '').trim(),
        _text = SurveyRequest.clampText(
          data['Text'] as String? ?? '',
          SurveyRequest.answerMaxLength,
        );

  late final String _questionId;
  late final String _text;

  String get questionId => _questionId;
  String get text => _text;

  Map<String, dynamic> toJson() => {
        'QuestionId': _questionId,
        'Text': _text,
      };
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
    _recipientIds = _idList(recipientIds, maxRecipients);
    _recipientAuthIds = _idList(recipientAuthIds, maxRecipients);
    _postIds = _idList(postIds, maxPosts);
    _dueDate = dueDate;
    _shareReplies = shareReplies;
    _shareWithMembers = shareWithMembers;
    _allowResubmit = allowResubmit;
    _unlockedAt = unlockedAt;
    _managerAuthIds = _idList(managerAuthIds, maxManagers);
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
    _recipientIds = _idList(data['RecipientIds'], maxRecipients);
    _recipientAuthIds = _idList(data['RecipientAuthIds'], maxRecipients);
    _postIds = _idList(data['PostIds'], maxPosts);
    _dueDate = _parseDateTime(data['DueDate']);
    _shareReplies = data['ShareReplies'] == true;
    _shareWithMembers = data['ShareWithMembers'] == true;
    _allowResubmit = data['AllowResubmit'] == true;
    _unlockedAt = _parseDateTime(data['UnlockedAt']);
    _managerAuthIds = _idList(data['ManagerAuthIds'], maxManagers);
    _createdByUserId = (data['CreatedByUserId'] as String? ?? '').trim();
    _createdAt = _parseDateTime(data['CreatedAt']);
    _updatedAt = _parseDateTime(data['UpdatedAt']);
  }

  static const int titleMaxLength = 120;
  static const int descriptionMaxLength = 2000;
  static const int promptMaxLength = 500;
  static const int answerMaxLength = 4000;
  static const int maxQuestions = 20;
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

  static List<String> _idList(final dynamic raw, final int max) {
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

  /// `'title'`, `'questions'`, or `'required'` when the request cannot be saved.
  String? validate() {
    if (_title.isEmpty) return 'title';
    if (_questions.isEmpty) return 'questions';
    if (_questions.any((question) => question.prompt.isEmpty)) {
      return 'questions';
    }
    if (_questions.every((question) => !question.required)) {
      return 'required';
    }
    if (_origin != SurveyOrigin.cellGroup) return 'origin';
    if (_cellGroupId.isEmpty) return 'cellGroup';
    return null;
  }

  /// Questions with no non-blank answer, in survey order.
  List<SurveyQuestion> questionsMissingAnswers(
    final List<SurveyAnswer> answers,
  ) {
    return _questionsMissing(answers, requiredOnly: false);
  }

  /// Required questions with no non-blank answer, in survey order.
  List<SurveyQuestion> questionsMissingRequiredAnswers(
    final List<SurveyAnswer> answers,
  ) {
    return _questionsMissing(answers, requiredOnly: true);
  }

  /// Optional questions with no non-blank answer, in survey order.
  List<SurveyQuestion> questionsMissingOptionalAnswers(
    final List<SurveyAnswer> answers,
  ) {
    final textById = _answerTextById(answers);
    return _questions
        .where((question) =>
            !question.required && (textById[question.id] ?? '').isEmpty)
        .toList(growable: false);
  }

  List<SurveyQuestion> _questionsMissing(
    final List<SurveyAnswer> answers, {
    required bool requiredOnly,
  }) {
    final textById = _answerTextById(answers);
    return _questions
        .where((question) =>
            (!requiredOnly || question.required) &&
            (textById[question.id] ?? '').isEmpty)
        .toList(growable: false);
  }

  static Map<String, String> _answerTextById(final List<SurveyAnswer> answers) {
    return {
      for (final answer in answers) answer.questionId: answer.text.trim(),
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

  /// One answer per current question, including blanks.
  List<SurveyAnswer> answersAligned(
      final Map<String, String> textByQuestionId) {
    return [
      for (final question in _questions)
        SurveyAnswer(
          questionId: question.id,
          text: textByQuestionId[question.id] ?? '',
        ),
    ];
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
      _recipientIds = _idList(value, maxRecipients);

  void setRecipientAuthIds(final List<String> value) =>
      _recipientAuthIds = _idList(value, maxRecipients);

  void setPostIds(final List<String> value) =>
      _postIds = _idList(value, maxPosts);

  void setDueDate(final DateTime? value) => _dueDate = value;

  void setShareReplies(final bool value) => _shareReplies = value;

  void setShareWithMembers(final bool value) => _shareWithMembers = value;

  void setAllowResubmit(final bool value) => _allowResubmit = value;

  void setUnlockedAt(final DateTime? value) => _unlockedAt = value;

  void setManagerAuthIds(final List<String> value) =>
      _managerAuthIds = _idList(value, maxManagers);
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

  String textFor(final String questionId) {
    for (final answer in _answers) {
      if (answer.questionId == questionId) return answer.text;
    }
    return '';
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
