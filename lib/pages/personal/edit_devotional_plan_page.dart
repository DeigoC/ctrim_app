import 'package:flutter/material.dart';

import '../../firebase/functions_manager.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/devotional_bible.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/dialog_manager.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/responsive_content.dart';

/// Area-admin start or rebase of the church reading plan.
class EditDevotionalPlanPage extends StatefulWidget {
  const EditDevotionalPlanPage({
    super.key,
    required this.rebase,
    this.initialBookIndex = 0,
    this.initialChapter = 1,
  });

  final bool rebase;
  final int initialBookIndex;
  final int initialChapter;

  @override
  State<EditDevotionalPlanPage> createState() => _EditDevotionalPlanPageState();
}

class _EditDevotionalPlanPageState extends State<EditDevotionalPlanPage> {
  final CloudFunctionManager _functions = CloudFunctionManager();
  late int _bookIndex;
  late int _chapter;
  late String _startDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _bookIndex =
        widget.initialBookIndex.clamp(0, DevotionalBible.books.length - 1);
    final book = DevotionalBible.books[_bookIndex];
    _chapter = widget.initialChapter.clamp(1, book.chapterCount);
    _startDate = DevotionalLondonDate.todayIso();
  }

  Future<void> _pickDate() async {
    final today =
        DevotionalLondonDate.parseIso(DevotionalLondonDate.todayIso())!;
    final initial = DevotionalLondonDate.parseIso(_startDate) ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(today.year - 1, today.month, today.day),
      lastDate: DateTime(today.year + 1, today.month, today.day),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = DevotionalLondonDate.format(
        picked.year,
        picked.month,
        picked.day,
      );
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      if (widget.rebase) {
        await _functions.rebaseDevotionalPlan(
          bookIndex: _bookIndex,
          chapter: _chapter,
        );
      } else {
        await _functions.setDevotionalPlanStart(
          startBookIndex: _bookIndex,
          startChapter: _chapter,
          startDate: _startDate,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final book = DevotionalBible.books[_bookIndex];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        leading: PermalinkAppBarLeading.homeOrNull(context),
        title: Text(
          widget.rebase ? l10n.devotionalsRebasePlan : l10n.devotionalsSetPlan,
        ),
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
      ),
      body: ResponsiveContent(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              widget.rebase
                  ? l10n.devotionalsPlanHelpRebase
                  : l10n.devotionalsPlanHelpStart,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _bookIndex,
              decoration: InputDecoration(
                labelText: l10n.devotionalsPlanBook,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              items: [
                for (final row in DevotionalBible.books)
                  DropdownMenuItem(
                    value: row.index,
                    child: Text(row.name),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value == null) return;
                      setState(() {
                        _bookIndex = value;
                        final next = DevotionalBible.books[value];
                        if (_chapter > next.chapterCount) {
                          _chapter = next.chapterCount;
                        }
                      });
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: ValueKey('chapter-$_bookIndex'),
              initialValue: _chapter,
              decoration: InputDecoration(
                labelText: l10n.devotionalsPlanChapter,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              items: [
                for (var i = 1; i <= book.chapterCount; i++)
                  DropdownMenuItem(value: i, child: Text('$i')),
              ],
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value == null) return;
                      setState(() => _chapter = value);
                    },
            ),
            if (!widget.rebase) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _saving ? null : _pickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('${l10n.devotionalsPlanStartDate}: $_startDate'),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
