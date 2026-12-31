import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/post_template.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/weekday_copy.dart';
import '../../../utility/app_links.dart';
import '../../../utility/blank_post_template.dart';
import '../../../utility/event_context.dart';
import '../../../utility/listing_motion_key.dart';
import '../../../utility/post_template_loader.dart';
import '../../../utility/responsive_layout.dart';
import '../../../widgets/app_search_bar.dart';
import '../../../widgets/common/listing_feed_fade.dart';
import '../../../widgets/common/load_progress_body.dart';
import '../../../widgets/paired_row_list.dart';
import '../../../widgets/posts/template_category_section.dart';
import '../../../widgets/common/copy_permalink_button.dart';
import '../../../widgets/responsive_content.dart';
import '../../../widgets/role_access_gate.dart';
import '../bulk_create_posts_page.dart';
import '../../../utility/load_error_guidance.dart';

/// Test hook so the picker can paint without Hive or Firestore.
@visibleForTesting
Future<List<PostTemplate>> Function()? debugLoadPostTemplates;

class SelectPostTemplatePage extends StatefulWidget {
  const SelectPostTemplatePage({
    super.key,
    required this.eventContext,
    this.bulkMode = false,
    this.sourcePostId,
    this.sourcePostParentId,
    this.sourcePostEventDate,
  });
  final EventContext eventContext;
  final bool bulkMode;
  final String? sourcePostId;
  final String? sourcePostParentId;
  final DateTime? sourcePostEventDate;

  @override
  State<SelectPostTemplatePage> createState() => _SelectPostTemplatePageState();
}

class _SelectPostTemplatePageState extends State<SelectPostTemplatePage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedLocation = 'All';
  List<PostTemplate> _allTemplates = [];
  final Set<PostTemplateCategory> _expandedCategories = {};
  String _filterExpandKey = '|All';

  bool _loading = true;
  Object? _loadError;
  String _loadStatusMessage = '';
  int _loadCompletedSteps = 0;
  int _loadTotalSteps = 4;
  bool _startedLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startedLoad) return;
    _startedLoad = true;
    _loadTemplates();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updateLoadProgress({
    required int completed,
    required int total,
    required String message,
  }) {
    if (!mounted) return;
    setState(() {
      _loadCompletedSteps = completed;
      _loadTotalSteps = total;
      _loadStatusMessage = message;
    });
  }

  Future<void> _loadTemplates() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _loading = true;
      _loadError = null;
      _loadStatusMessage = l10n.templatePickerCheckingCache;
      _loadCompletedSteps = 0;
      _loadTotalSteps = 4;
    });

    try {
      final debugLoad = debugLoadPostTemplates;
      final templates = List<PostTemplate>.from(
        debugLoad != null
            ? await debugLoad()
            : await PostTemplateLoader.load(
                forceRemote: widget.bulkMode,
                onProgress: (
                    {required completed, required total, required message}) {
                  _updateLoadProgress(
                      completed: completed, total: total, message: message);
                },
              ),
      );
      if (!mounted) return;

      templates.sort((a, b) => a.title.compareTo(b.title));
      if (!widget.bulkMode) {
        templates.add(BlankPostTemplate.create());
      }

      setState(() {
        _allTemplates = templates;
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('Error fetching templates: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loadError = LoadFailure.capture(e, st);
        _loading = false;
      });
    }
  }

  final TextStyle _cardTitleStyle = const TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.15,
  );

  final TextStyle _cardContentStyle = const TextStyle(
    fontSize: 14,
    height: 1.4,
  );

  final TextStyle _cardMetaStyle = const TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return RoleAccessGate(
      allow: (user) => user.canManagePostTemplates,
      deniedMessage: l10n.templatePickerDenied,
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(widget.bulkMode
              ? l10n.bulkCreateTitle
              : l10n.templatePickerTitle),
          backgroundColor: colorScheme.surface,
          elevation: 0,
          scrolledUnderElevation: 1,
        ),
        body: Column(
          children: [
            if (!_loading && _loadError == null)
              _buildSearchAndFilters(colorScheme),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(ColorScheme colorScheme) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant,
            width: 0.5,
          ),
        ),
      ),
      child: ResponsiveContent(
        narrowPadding: 16,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              AppSearchBar(
                controller: _searchController,
                hintText: l10n.templatePickerSearch,
                onChanged: _onSearchChanged,
              ),
              const SizedBox(height: 12),
              if (_allTemplates.isNotEmpty) _buildLocationFilter(colorScheme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationFilter(ColorScheme colorScheme) {
    final l10n = AppLocalizations.of(context)!;
    final locations = _getAvailableLocations();

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: locations.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final location = locations[index];
          final isSelected = _selectedLocation == location;

          return FilterChip(
            label: Text(
                location == 'All' ? l10n.templatePickerAllLocations : location),
            selected: isSelected,
            onSelected: (selected) => _onLocationChanged(location),
            backgroundColor: colorScheme.surfaceContainerHighest,
            selectedColor: colorScheme.primaryContainer,
            checkmarkColor: colorScheme.onPrimaryContainer,
            labelStyle: TextStyle(
              color: isSelected
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
            side: BorderSide(
              color:
                  isSelected ? colorScheme.primary : colorScheme.outlineVariant,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_loading || _loadError != null) {
      return LoadProgressBody(
        message: _loadStatusMessage,
        completedSteps: _loadCompletedSteps,
        totalSteps: _loadTotalSteps,
        error: _loadError,
        errorTitle: AppLocalizations.of(context)!.templatePickerLoadError,
        onRetry: _loadTemplates,
      );
    }

    final filtered = _getFilteredTemplates(_allTemplates);
    return ListingFeedFadeBox(
      motionKey: ListingMotionKey.templates(
        searching: _searchQuery.isNotEmpty,
        empty: filtered.isEmpty,
        location: _selectedLocation,
      ),
      child:
          filtered.isEmpty ? _buildEmptyState() : _buildBodyWithData(filtered),
    );
  }

  Widget _buildEmptyState() {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.templatePickerEmptyTitle,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty
                  ? l10n.templatePickerEmptySearch
                  : l10n.templatePickerEmptyNone,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            if (_searchQuery.isNotEmpty || _selectedLocation != 'All') ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.clear_all),
                label: Text(l10n.templatePickerClearFilters),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBodyWithData(final List<PostTemplate> templates) {
    final blankTemplates = templates.where((t) => t.id == 'blank').toList();
    final realTemplates = templates.where((t) => t.id != 'blank').toList();
    final hideEmptySections =
        _searchQuery.isNotEmpty || _selectedLocation != 'All';

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isWide = ResponsiveLayout.isWideScreenOf(context);
        final horizontalPadding = isWide
            ? ((width - ResponsiveLayout.maxContentWidth(width)) / 2)
                .clamp(16.0, double.infinity)
            : 16.0;

        return ListView(
          padding:
              EdgeInsets.fromLTRB(horizontalPadding, 16, horizontalPadding, 16),
          children: [
            for (var i = 0; i < blankTemplates.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _buildTemplateTile(blankTemplates[i]),
            ],
            ..._buildVisibleCategorySections(
              realTemplates: realTemplates,
              isWide: isWide,
              hideEmptySections: hideEmptySections,
              insertLeadingGap: blankTemplates.isNotEmpty,
            ),
          ],
        );
      },
    );
  }

  List<Widget> _buildVisibleCategorySections({
    required List<PostTemplate> realTemplates,
    required bool isWide,
    required bool hideEmptySections,
    required bool insertLeadingGap,
  }) {
    final sections =
        <({PostTemplateCategory category, List<PostTemplate> templates})>[];
    for (final category in PostTemplateCategory.displayOrder) {
      final items = realTemplates.where((t) => t.category == category).toList();
      if (items.isEmpty && hideEmptySections) continue;
      sections.add((category: category, templates: items));
    }

    final widgets = <Widget>[];
    for (var i = 0; i < sections.length; i++) {
      if (insertLeadingGap || i > 0) {
        widgets.add(const SizedBox(height: 20));
      }
      widgets.add(
        _buildCategorySection(
          category: sections[i].category,
          templates: sections[i].templates,
          isWide: isWide,
        ),
      );
    }
    return widgets;
  }

  Widget _buildCategorySection({
    required PostTemplateCategory category,
    required List<PostTemplate> templates,
    required bool isWide,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final expanded = _expandedCategories.contains(category);

    return TemplateCategorySection(
      category: category,
      templateCount: templates.length,
      expanded: expanded,
      onToggle: () => _toggleCategory(category),
      child: templates.isEmpty
          ? Text(
              l10n.templatePickerNoCategory(
                localizedTemplateCategoryLabel(l10n, category).toLowerCase(),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            )
          : _buildSectionTiles(templates, isWide),
    );
  }

  Widget _buildSectionTiles(List<PostTemplate> templates, bool isWide) {
    if (!isWide) {
      return Column(
        children: [
          for (var i = 0; i < templates.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _buildTemplateTile(templates[i]),
          ],
        ],
      );
    }

    return PairedRowList(
      itemCount: templates.length,
      runSpacing: 12,
      itemBuilder: (_, index) => _buildTemplateTile(templates[index]),
    );
  }

  Widget _buildTemplateTile(final PostTemplate template) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isBlankTemplate = template.id == 'blank';
    final title =
        isBlankTemplate ? l10n.templatePickerBlankTitle : template.title;
    final description = isBlankTemplate
        ? l10n.templatePickerBlankDescription
        : template.description;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isBlankTemplate
              ? colorScheme.primary.withValues(alpha: 0.5)
              : colorScheme.outlineVariant,
          width: isBlankTemplate ? 2 : 1,
        ),
      ),
      color: isBlankTemplate
          ? colorScheme.primaryContainer.withValues(alpha: 0.3)
          : colorScheme.surfaceContainerLow,
      child: InkWell(
        onTap: () => widget.bulkMode
            ? _onBulkAddPostTap(template)
            : _onAddPostTap(template),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Template Icon
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isBlankTemplate
                          ? colorScheme.primary.withValues(alpha: 0.2)
                          : colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isBlankTemplate ? Icons.edit_note : Icons.description,
                      color: isBlankTemplate
                          ? colorScheme.primary
                          : colorScheme.onSecondaryContainer,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Title and Actions
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: _cardTitleStyle.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                            if (isBlankTemplate)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  l10n.templatePickerBlankBadge,
                                  style: TextStyle(
                                    color: colorScheme.onPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: _cardContentStyle.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (!isBlankTemplate) ...[
                const SizedBox(height: 16),
                // Template Details
                _buildTemplateDetails(template, colorScheme),
              ],

              const SizedBox(height: 16),
              // Action Row
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => widget.bulkMode
                          ? _onBulkAddPostTap(template)
                          : _onAddPostTap(template),
                      style: FilledButton.styleFrom(
                        backgroundColor: isBlankTemplate
                            ? colorScheme.primary
                            : colorScheme.secondaryContainer,
                        foregroundColor: isBlankTemplate
                            ? colorScheme.onPrimary
                            : colorScheme.onSecondaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: Icon(
                        widget.bulkMode
                            ? Icons.calendar_month
                            : (isBlankTemplate
                                ? Icons.create
                                : Icons.add_circle_outline),
                        size: 18,
                      ),
                      label: Text(
                        widget.bulkMode
                            ? l10n.templatePickerBulkCreate
                            : (isBlankTemplate
                                ? l10n.templatePickerStartBlank
                                : l10n.templatePickerUse),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (!widget.bulkMode)
                    CopyPermalinkButton(
                      url: AppLinks.newPostUrl(
                        templateId: template.id,
                        parentId: widget.eventContext.metadata.parentID,
                      ),
                      iconOnly: true,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemplateDetails(PostTemplate template, ColorScheme colorScheme) {
    final l10n = AppLocalizations.of(context)!;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        // Location
        if (template.location.isNotEmpty)
          _buildDetailChip(
            Icons.location_on_outlined,
            template.location,
            colorScheme,
          ),

        // Time info
        if (template.startTime != null)
          _buildDetailChip(
            template.allDay ? Icons.event : Icons.access_time,
            template.allDay
                ? l10n.templatePickerAllDay
                : DateFormat.jm().format(template.startTime!),
            colorScheme,
          ),

        // Online indicator
        if (template.online)
          _buildDetailChip(
            Icons.videocam,
            l10n.templatePickerOnline,
            colorScheme,
          ),
        if (template.schedulePresets.length > 1)
          _buildDetailChip(
            Icons.view_timeline_outlined,
            l10n.templatePickerSchedulePresetCount(
                template.schedulePresets.length),
            colorScheme,
          ),
        if (template.expectedAttendancePresets.length > 1)
          _buildDetailChip(
            Icons.groups_outlined,
            l10n.templatePickerExpectedPresetCount(
                template.expectedAttendancePresets.length),
            colorScheme,
          ),
      ],
    );
  }

  Widget _buildDetailChip(
      IconData icon, String label, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colorScheme.outlineVariant,
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: _cardMetaStyle.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // * Logic
  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _expandCategoriesMatchingFilters();
    });
  }

  void _onLocationChanged(String location) {
    setState(() {
      _selectedLocation = location;
      _expandCategoriesMatchingFilters();
    });
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedLocation = 'All';
      _expandCategoriesMatchingFilters();
    });
  }

  void _toggleCategory(final PostTemplateCategory category) {
    setState(() {
      if (_expandedCategories.contains(category)) {
        _expandedCategories.remove(category);
      } else {
        _expandedCategories.add(category);
      }
    });
  }

  /// Opens a kind that has matches when search or location changes.
  ///
  /// Clearing the filters leaves whatever the user opened.
  void _expandCategoriesMatchingFilters() {
    final key = '$_searchQuery|$_selectedLocation';
    if (key == _filterExpandKey) return;
    _filterExpandKey = key;
    if (_searchQuery.isEmpty && _selectedLocation == 'All') return;

    final filtered = _getFilteredTemplates(_allTemplates);
    for (final category in PostTemplateCategory.displayOrder) {
      final hasMatch = filtered.any(
        (template) => template.id != 'blank' && template.category == category,
      );
      if (hasMatch) _expandedCategories.add(category);
    }
  }

  List<String> _getAvailableLocations() {
    final locations = <String>{};
    for (final template in _allTemplates) {
      if (template.id == 'blank') continue;
      if (template.location.isNotEmpty) {
        locations.add(template.location);
      }
    }
    final sorted = locations.toList()..sort();
    return ['All', ...sorted];
  }

  List<PostTemplate> _getFilteredTemplates(List<PostTemplate> templates) {
    final l10n = AppLocalizations.of(context)!;
    return templates.where((template) {
      final isBlank = template.id == 'blank';
      final title = isBlank ? l10n.templatePickerBlankTitle : template.title;
      final description =
          isBlank ? l10n.templatePickerBlankDescription : template.description;
      final categoryLabel =
          localizedTemplateCategoryLabel(l10n, template.category);

      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchesSearch = title.toLowerCase().contains(query) ||
            description.toLowerCase().contains(query) ||
            template.location.toLowerCase().contains(query) ||
            categoryLabel.toLowerCase().contains(query);

        if (!matchesSearch) return false;
      }

      // Location filter — blank slate stays available regardless of location.
      if (!isBlank && _selectedLocation != 'All') {
        if (template.location != _selectedLocation) return false;
      }

      return true;
    }).toList();
  }

  void _onBulkAddPostTap(final PostTemplate template) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BulkCreatePostsPage(
          template: template,
          sourcePostId: widget.sourcePostId,
          sourcePostParentId: widget.sourcePostParentId,
          sourcePostEventDate: widget.sourcePostEventDate,
        ),
      ),
    );
  }

  Future<void> _onAddPostTap(final PostTemplate postTemplate) async {
    await AppLinks.openNewPost(
      context,
      templateId: postTemplate.id,
      parentId: widget.eventContext.metadata.parentID,
    );
  }
}
