import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/user_tag.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/volunteer_role_helpers.dart';
import 'refine_sheet_primitives.dart';

/// Sort options for the People directory refine sheet.
enum PeopleRefineSortMode { surname, tags }

/// Shared refine body for [ViewAllUsersPage] and [SelectUsersPage].
///
/// First paint: Location, Show, Sort (when enabled).
/// Nested under More filters: Roles, Ministry wall, Hidden & archived.
class PeopleRefineSheetBody extends StatelessWidget {
  const PeopleRefineSheetBody({
    super.key,
    required this.locationFilter,
    required this.locationOptions,
    required this.onLocationSelected,
    required this.servingOnly,
    required this.placeholdersOnly,
    required this.onShowChanged,
    required this.selectedTagIDs,
    required this.activeTags,
    required this.onToggleTag,
    required this.onClear,
    required this.showClear,
    this.locationLocked = false,
    this.showPlaceholdersOption = true,
    this.showSelectedOnlyOption = false,
    this.selectedOnly = false,
    this.onSelectedOnlyChanged,
    this.sortMode,
    this.onSortChanged,
    this.selectedRoles,
    this.onRolesChanged,
    this.showInactive = false,
    this.showInactiveOption = false,
    this.onShowInactiveChanged,
  });

  final String locationFilter;
  final List<String> locationOptions;
  final ValueChanged<String> onLocationSelected;
  final bool locationLocked;

  final bool servingOnly;
  final bool placeholdersOnly;
  final bool showPlaceholdersOption;
  final void Function({required bool servingOnly, required bool placeholdersOnly})
      onShowChanged;

  /// People picker only: list the people already ticked.
  final bool showSelectedOnlyOption;
  final bool selectedOnly;
  final ValueChanged<bool>? onSelectedOnlyChanged;

  final PeopleRefineSortMode? sortMode;
  final ValueChanged<PeopleRefineSortMode>? onSortChanged;

  final Set<VolunteerRoleKind>? selectedRoles;
  final ValueChanged<Set<VolunteerRoleKind>>? onRolesChanged;

  final Set<String> selectedTagIDs;
  final List<UserTag> activeTags;
  final ValueChanged<UserTag> onToggleTag;

  final bool showInactive;
  final bool showInactiveOption;
  final ValueChanged<bool>? onShowInactiveChanged;

  final VoidCallback onClear;
  final bool showClear;

  bool get _showRolesAndMinistries =>
      !placeholdersOnly || servingOnly;

  bool get _hasMoreFilters {
    final roles = selectedRoles != null && _showRolesAndMinistries;
    final ministries = activeTags.isNotEmpty && _showRolesAndMinistries;
    return roles || ministries || showInactiveOption;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!locationLocked) ...[
          RefineSheetSectionLabel(l10n.volunteersFilterLocationSection),
          RefineLocationChips(
            locations: locationOptions,
            selected: locationFilter,
            onSelected: onLocationSelected,
          ),
        ],
        RefineSheetSectionLabel(l10n.volunteersFilterShowSection),
        _ShowFilterControls(
          servingOnly: servingOnly,
          placeholdersOnly: placeholdersOnly,
          showPlaceholdersOption: showPlaceholdersOption,
          onShowChanged: onShowChanged,
          showSelectedOnlyOption: showSelectedOnlyOption,
          selectedOnly: selectedOnly,
          onSelectedOnlyChanged: onSelectedOnlyChanged,
        ),
        if (sortMode != null && onSortChanged != null) ...[
          RefineSheetSectionLabel(l10n.volunteersSortLabel),
          RefineSheetChipWrap(
            children: [
              FilterChip(
                label: Text(l10n.volunteersSortSurname),
                selected: sortMode == PeopleRefineSortMode.surname,
                onSelected: (selected) {
                  if (!selected) return;
                  onSortChanged!(PeopleRefineSortMode.surname);
                },
              ),
              FilterChip(
                label: Text(l10n.volunteersSortTags),
                selected: sortMode == PeopleRefineSortMode.tags,
                onSelected: (selected) {
                  if (!selected) return;
                  onSortChanged!(PeopleRefineSortMode.tags);
                },
              ),
            ],
          ),
        ],
        if (_showRolesAndMinistries && selectedTagIDs.isNotEmpty)
          RefineMinistrySummary(
            tags: activeTags,
            selectedIds: selectedTagIDs,
          ),
        if (_hasMoreFilters)
          RefineMoreFilters(
            initiallyExpanded: selectedTagIDs.isNotEmpty ||
                (selectedRoles?.isNotEmpty ?? false) ||
                showInactive,
            children: [
              if (selectedRoles != null &&
                  onRolesChanged != null &&
                  _showRolesAndMinistries) ...[
                RefineSheetSectionLabel(l10n.volunteersFilterRolesSection),
                RefineSheetChipWrap(
                  children: [
                    FilterChip(
                      label: Text(l10n.volunteersFilterLeaders),
                      selected:
                          selectedRoles!.contains(VolunteerRoleKind.leader),
                      onSelected: (selected) => onRolesChanged!(
                        selected
                            ? VolunteerRoleHelpers.toggleRole(
                                current: selectedRoles!,
                                role: VolunteerRoleKind.leader,
                              )
                            : (Set<VolunteerRoleKind>.from(selectedRoles!)
                              ..remove(VolunteerRoleKind.leader)),
                      ),
                    ),
                    FilterChip(
                      label: Text(l10n.volunteersFilterAdmins),
                      selected: selectedRoles!
                          .contains(VolunteerRoleKind.areaAdmin),
                      onSelected: (selected) => onRolesChanged!(
                        selected
                            ? VolunteerRoleHelpers.toggleRole(
                                current: selectedRoles!,
                                role: VolunteerRoleKind.areaAdmin,
                              )
                            : (Set<VolunteerRoleKind>.from(selectedRoles!)
                              ..remove(VolunteerRoleKind.areaAdmin)),
                      ),
                    ),
                    FilterChip(
                      label: Text(l10n.volunteersFilterCellGroupLeaders),
                      selected: selectedRoles!
                          .contains(VolunteerRoleKind.cellGroupLeader),
                      onSelected: (selected) => onRolesChanged!(
                        selected
                            ? VolunteerRoleHelpers.toggleRole(
                                current: selectedRoles!,
                                role: VolunteerRoleKind.cellGroupLeader,
                              )
                            : (Set<VolunteerRoleKind>.from(selectedRoles!)
                              ..remove(VolunteerRoleKind.cellGroupLeader)),
                      ),
                    ),
                  ],
                ),
              ],
              if (activeTags.isNotEmpty && _showRolesAndMinistries) ...[
                RefineSheetSectionLabel(l10n.volunteersFilterTeamsSection),
                RefineMinistryChips(
                  tags: activeTags,
                  selectedIds: selectedTagIDs,
                  onToggle: onToggleTag,
                ),
              ],
              if (showInactiveOption && onShowInactiveChanged != null)
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  title: Text(l10n.volunteersShowInactive),
                  subtitle: Text(l10n.volunteersShowInactiveSheetHint),
                  value: showInactive,
                  onChanged: onShowInactiveChanged,
                ),
            ],
          ),
        if (showClear)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onClear,
                child: Text(l10n.volunteersClearFilters),
              ),
            ),
          ),
      ],
    );
  }
}

class _ShowFilterControls extends StatelessWidget {
  const _ShowFilterControls({
    required this.servingOnly,
    required this.placeholdersOnly,
    required this.showPlaceholdersOption,
    required this.onShowChanged,
    required this.showSelectedOnlyOption,
    required this.selectedOnly,
    required this.onSelectedOnlyChanged,
  });

  final bool servingOnly;
  final bool placeholdersOnly;
  final bool showPlaceholdersOption;
  final void Function({required bool servingOnly, required bool placeholdersOnly})
      onShowChanged;
  final bool showSelectedOnlyOption;
  final bool selectedOnly;
  final ValueChanged<bool>? onSelectedOnlyChanged;

  String _hint(AppLocalizations l10n) {
    if (selectedOnly) return l10n.selectUsersFilterSelectedHint;
    if (servingOnly && placeholdersOnly) {
      return l10n.volunteersFilterAudienceHintBoth;
    }
    if (placeholdersOnly) return l10n.volunteersFilterAudienceHintPlaceholders;
    if (servingOnly) return l10n.volunteersFilterServingSubtitle;
    return l10n.volunteersFilterAudienceHintEveryone;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                label: Text(l10n.volunteersFilterEveryone),
                selected: !servingOnly && !placeholdersOnly,
                onSelected: (selected) {
                  if (!selected) return;
                  HapticFeedback.selectionClick();
                  onShowChanged(servingOnly: false, placeholdersOnly: false);
                },
              ),
              FilterChip(
                label: Text(l10n.volunteersFilterServing),
                selected: servingOnly,
                onSelected: (selected) {
                  HapticFeedback.selectionClick();
                  onShowChanged(
                    servingOnly: selected,
                    placeholdersOnly: placeholdersOnly,
                  );
                },
              ),
              if (showPlaceholdersOption)
                FilterChip(
                  label: Text(l10n.volunteersShowPlaceholders),
                  selected: placeholdersOnly,
                  onSelected: (selected) {
                    HapticFeedback.selectionClick();
                    onShowChanged(
                      servingOnly: servingOnly,
                      placeholdersOnly: selected,
                    );
                  },
                ),
              if (showSelectedOnlyOption && onSelectedOnlyChanged != null)
                FilterChip(
                  label: Text(l10n.selectUsersFilterSelected),
                  selected: selectedOnly,
                  onSelected: (selected) {
                    HapticFeedback.selectionClick();
                    onSelectedOnlyChanged!(selected);
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _hint(l10n),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared show-filter mutation used by the directory (and picker via the body).
void applyPeopleRefineShow({
  required bool servingOnly,
  required bool placeholdersOnly,
  required void Function(bool servingOnly, bool placeholdersOnly) assign,
  void Function()? clearRolesAndTagsWhenPlaceholdersOnly,
}) {
  assign(servingOnly, placeholdersOnly);
  if (placeholdersOnly && !servingOnly) {
    clearRolesAndTagsWhenPlaceholdersOnly?.call();
  }
}
