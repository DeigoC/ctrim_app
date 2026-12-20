import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/event_db_manager.dart';
import '../../models/event/event_head.dart';
import '../../models/post_tag.dart';
import '../../models/survey_request.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/catalog/post_tag_chip.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/posts/post_head.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/surveys/survey_empty_state.dart';
import '../../utility/load_error_guidance.dart';

/// Multi-select of bulletin posts. A post tag narrows the list. The survey
/// does not have to be about posts the leader wrote.
class SelectSurveyPostsPage extends StatefulWidget {
  const SelectSurveyPostsPage({super.key, required this.selectedIds});

  final List<String> selectedIds;

  @override
  State<SelectSurveyPostsPage> createState() => _SelectSurveyPostsPageState();
}

class _SelectSurveyPostsPageState extends State<SelectSurveyPostsPage> {
  final TextEditingController _search = TextEditingController();
  final List<String> _selected = [];
  List<EventHead> _heads = const [];
  bool _loading = true;
  bool _allowPop = false;
  Object? _error;
  String? _tagId;

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.selectedIds);
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final now = DateTime.now();
      final ranged = await EventHeadDBManager().fetchHeadsWithEventDateInRange(
        startInclusive: DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 120)),
        endExclusive: DateTime(now.year, now.month, now.day)
            .add(const Duration(days: 90)),
      );
      final have = ranged.map((head) => head.id).toSet();
      final missing = _selected.where((id) => !have.contains(id)).toList();
      final extra = missing.isEmpty
          ? const <EventHead>[]
          : await EventHeadDBManager().fetchExistingHeadsFromList(missing);
      final byId = <String, EventHead>{
        for (final head in ranged) head.id: head,
        for (final head in extra) head.id: head,
      };
      if (!mounted) return;
      setState(() {
        _heads = byId.values.toList();
        _loading = false;
      });
    } catch (error, stack) {
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(error, stack);
        _loading = false;
      });
    }
  }

  void _finish() {
    if (_allowPop) return;
    setState(() => _allowPop = true);
    final selected = List<String>.from(_selected);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(selected);
    });
  }

  void _toggle(String id) {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
        return;
      }
      if (_selected.length >= SurveyRequest.maxPosts) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.surveysPostLimit)),
        );
        return;
      }
      _selected.add(id);
    });
  }

  List<EventHead> _visible() {
    final query = _search.text.trim().toLowerCase();
    final tagId = _tagId;
    final heads = _heads.where((head) {
      if (tagId != null && !head.hasTag(tagId)) return false;
      if (query.isEmpty) return true;
      return head.title.toLowerCase().contains(query);
    }).toList();
    heads.sort((a, b) {
      final aDate = a.eventDate;
      final bDate = b.eventDate;
      if (aDate == null && bDate == null) {
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    return heads;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    context.select((AppContext c) => c.catalogsEpoch);
    final tags = Provider.of<AppContext>(context, listen: false).activePostTags;
    final heads = _loading || _error != null ? const <EventHead>[] : _visible();

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _finish();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
              title: Text(l10n.surveysSelectPostsTitle),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _finish,
              ),
              actions: [
                TextButton(onPressed: _finish, child: Text(l10n.surveysDone)),
              ],
            ),
            if (_loading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.surveysLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.surveysLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                  error: _error,
                  onRetry: _load,
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppSearchBar(
                          controller: _search,
                          hintText: l10n.surveysSelectPostsSearch,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        _TagFilters(
                          tags: tags,
                          selectedId: _tagId,
                          allLabel: l10n.surveysAllTags,
                          onSelected: (id) => setState(() => _tagId = id),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (heads.isEmpty)
                SliverToBoxAdapter(
                  child: ResponsiveContent(
                    child: SurveyEmptyState(
                      icon: Icons.article_outlined,
                      title: l10n.surveysNoPostsMatch,
                      body: l10n.surveysPostsHint,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  sliver: SliverList.separated(
                    itemCount: heads.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final head = heads[index];
                      final selected = _selected.contains(head.id);
                      return ResponsiveContent(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: selected,
                              onChanged: (_) => _toggle(head.id),
                            ),
                            Expanded(
                              child: PostHead(
                                thisHead: head,
                                updatePost: () {
                                  if (mounted) setState(() {});
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TagFilters extends StatelessWidget {
  const _TagFilters({
    required this.tags,
    required this.selectedId,
    required this.allLabel,
    required this.onSelected,
  });

  final List<PostTag> tags;
  final String? selectedId;
  final String allLabel;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ColoredChip(
            label: allLabel,
            dense: true,
            selected: selectedId == null,
            onTap: () => onSelected(null),
          ),
          for (final tag in tags) ...[
            const SizedBox(width: 8),
            PostTagChip(
              tag: tag,
              dense: true,
              selected: selectedId == tag.id,
              onTap: () => onSelected(selectedId == tag.id ? null : tag.id),
            ),
          ],
        ],
      ),
    );
  }
}
