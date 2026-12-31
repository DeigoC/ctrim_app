import 'package:flutter/material.dart';

import '../../models/info/info_parsing.dart';
import '../../models/survey_request.dart';
import '../../src/localization/app_localizations.dart';
import '../quill_editor_wrapper.dart';

/// Answer controls for one survey question.
class SurveyQuestionForm extends StatefulWidget {
  const SurveyQuestionForm({
    super.key,
    required this.question,
    required this.answer,
    required this.readOnly,
    this.onChanged,
  });

  final SurveyQuestion question;
  final SurveyAnswer answer;
  final bool readOnly;
  final ValueChanged<SurveyAnswer>? onChanged;

  @override
  State<SurveyQuestionForm> createState() => _SurveyQuestionFormState();
}

class _SurveyQuestionFormState extends State<SurveyQuestionForm> {
  late final TextEditingController _short;

  @override
  void initState() {
    super.initState();
    _short = TextEditingController(text: widget.answer.text);
  }

  @override
  void didUpdateWidget(covariant SurveyQuestionForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.question.id != oldWidget.question.id ||
        widget.question.type != oldWidget.question.type) {
      _short.text = widget.answer.text;
    }
  }

  @override
  void dispose() {
    _short.dispose();
    super.dispose();
  }

  void _emit(SurveyAnswer answer) => widget.onChanged?.call(answer);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: widget.readOnly,
      child: _buildField(context),
    );
  }

  Widget _buildField(BuildContext context) {
    final question = widget.question;
    if (question.isLongText) {
      return _QuillAnswer(
        question: question,
        answer: widget.answer,
        readOnly: widget.readOnly,
        onChanged: widget.onChanged,
      );
    }
    if (question.isSingleChoice) {
      return _SingleChoiceAnswer(
        question: question,
        answer: widget.answer,
        readOnly: widget.readOnly,
        onChanged: widget.onChanged,
      );
    }
    if (question.isMultiChoice) {
      return _MultiChoiceAnswer(
        question: question,
        answer: widget.answer,
        readOnly: widget.readOnly,
        onChanged: widget.onChanged,
      );
    }
    if (question.isRanking) {
      return _RankingAnswer(
        question: question,
        answer: widget.answer,
        readOnly: widget.readOnly,
        onChanged: widget.onChanged,
      );
    }
    return TextField(
      controller: _short,
      readOnly: widget.readOnly,
      enableInteractiveSelection: !widget.readOnly,
      textCapitalization: TextCapitalization.sentences,
      minLines: 3,
      maxLines: 8,
      maxLength: SurveyRequest.answerMaxLength,
      onChanged: widget.readOnly
          ? null
          : (value) => _emit(
                SurveyAnswer(
                  questionId: question.id,
                  type: question.type,
                  text: value,
                ),
              ),
      decoration: InputDecoration(
        hintText: AppLocalizations.of(context)!.surveysAnswerHint,
        filled: true,
        alignLabelWithHint: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

class _QuillAnswer extends StatelessWidget {
  const _QuillAnswer({
    required this.question,
    required this.answer,
    required this.readOnly,
    this.onChanged,
  });

  final SurveyQuestion question;
  final SurveyAnswer answer;
  final bool readOnly;
  final ValueChanged<SurveyAnswer>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final json = answer.quill.isEmpty
        ? InfoParsing.defaultBody()
        : answer.quill.toList();
    if (readOnly) {
      if (InfoParsing.isEmptyBody(json)) {
        return Text(
          l10n.surveysNoAnswer,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        );
      }
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: QuillViewerWidget(
          jsonContent: json,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: QuillEditorWidget(
        jsonContent: json,
        expands: false,
        minHeight: 160,
        maxHeight: 360,
        showImageButton: true,
        placeholder: l10n.surveysAnswerHint,
        onDocumentChanged: (next) => onChanged?.call(
          SurveyAnswer(
            questionId: question.id,
            type: question.type,
            quill: next,
          ),
        ),
      ),
    );
  }
}

class _SingleChoiceAnswer extends StatelessWidget {
  const _SingleChoiceAnswer({
    required this.question,
    required this.answer,
    required this.readOnly,
    this.onChanged,
  });

  final SurveyQuestion question;
  final SurveyAnswer answer;
  final bool readOnly;
  final ValueChanged<SurveyAnswer>? onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = answer.optionIds.isEmpty ? null : answer.optionIds.first;
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: readOnly
          ? (_) {}
          : (value) {
              if (value == null) return;
              onChanged?.call(
                SurveyAnswer(
                  questionId: question.id,
                  type: question.type,
                  optionIds: [value],
                ),
              );
            },
      child: Column(
        children: [
          for (final option in question.options)
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              title: Text(option.label),
              value: option.id,
            ),
        ],
      ),
    );
  }
}

class _MultiChoiceAnswer extends StatelessWidget {
  const _MultiChoiceAnswer({
    required this.question,
    required this.answer,
    required this.readOnly,
    this.onChanged,
  });

  final SurveyQuestion question;
  final SurveyAnswer answer;
  final bool readOnly;
  final ValueChanged<SurveyAnswer>? onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = answer.optionIds.toSet();
    return Column(
      children: [
        for (final option in question.options)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(option.label),
            value: selected.contains(option.id),
            onChanged: readOnly
                ? null
                : (checked) {
                    final next = [...answer.optionIds];
                    if (checked == true) {
                      if (!next.contains(option.id)) next.add(option.id);
                    } else {
                      next.remove(option.id);
                    }
                    onChanged?.call(
                      SurveyAnswer(
                        questionId: question.id,
                        type: question.type,
                        optionIds: next,
                      ),
                    );
                  },
          ),
      ],
    );
  }
}

class _RankingAnswer extends StatelessWidget {
  const _RankingAnswer({
    required this.question,
    required this.answer,
    required this.readOnly,
    this.onChanged,
  });

  final SurveyQuestion question;
  final SurveyAnswer answer;
  final bool readOnly;
  final ValueChanged<SurveyAnswer>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final order = SurveyRequest.adaptAnswer(
      question: question,
      stored: answer,
    ).optionIds;
    final tiles = [
      for (var i = 0; i < order.length; i++)
        ListTile(
          key: ValueKey(order[i]),
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 14,
            child: Text('${i + 1}'),
          ),
          title: Text(question.labelFor(order[i]) ?? order[i]),
          trailing: readOnly ? null : const Icon(Icons.drag_handle),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.surveysRankingHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        if (readOnly)
          Column(children: tiles)
        else
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: true,
            onReorder: (oldIndex, newIndex) {
              final next = [...order];
              if (newIndex > oldIndex) newIndex -= 1;
              final moved = next.removeAt(oldIndex);
              next.insert(newIndex, moved);
              onChanged?.call(
                SurveyAnswer(
                  questionId: question.id,
                  type: question.type,
                  optionIds: next,
                ),
              );
            },
            children: tiles,
          ),
      ],
    );
  }
}

/// Read-only print of one stored answer, matching the question type.
class SurveyAnswerView extends StatelessWidget {
  const SurveyAnswerView({
    super.key,
    required this.question,
    required this.answer,
  });

  final SurveyQuestion question;
  final SurveyAnswer? answer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final adapted = SurveyRequest.adaptAnswer(
      question: question,
      stored: answer,
    );
    final filled = SurveyRequest.answerIsFilled(question, adapted);

    if (question.isLongText) {
      if (!filled) {
        return Text(
          l10n.surveysNoAnswer,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        );
      }
      return QuillViewerWidget(jsonContent: adapted.quill.toList());
    }

    if (question.isRanking || question.needsOptions) {
      if (!filled && !question.isRanking) {
        return Text(
          l10n.surveysNoAnswer,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        );
      }
      final labels = [
        for (final id in adapted.optionIds) question.labelFor(id) ?? id,
      ];
      if (labels.isEmpty) {
        return Text(
          l10n.surveysNoAnswer,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        );
      }
      if (question.isRanking) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < labels.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${i + 1}. ${labels[i]}',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
          ],
        );
      }
      return Text(
        labels.join(', '),
        style: theme.textTheme.bodyLarge,
      );
    }

    final text = adapted.plainText.trim();
    return Text(
      text.isEmpty ? l10n.surveysNoAnswer : text,
      style: theme.textTheme.bodyLarge?.copyWith(
        color:
            text.isEmpty ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
      ),
    );
  }
}
