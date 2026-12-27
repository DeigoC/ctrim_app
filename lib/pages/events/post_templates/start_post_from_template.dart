import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/post_template.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/app_context.dart';
import '../../../utility/bulk_post_dates.dart';
import '../../../utility/cell_group_meeting_setup.dart';
import '../../../utility/event_context.dart';
import '../../../utility/post_template_mapper.dart';
import '../../../widgets/posts/expected_attendance_preset_picker.dart';
import '../../../widgets/posts/schedule_preset_picker.dart';

/// Date (when the template is dated), optional schedule preset, then a draft
/// [EventContext] ready for [AddEventPage].
///
/// Returns null when the leader cancels a picker. [parentID] is the new
/// post's parent. [ensureCellGroupIDs] are merged onto the template's cell
/// groups so a meeting started from a group page still appears in that
/// group's trail.
Future<EventContext?> preparePostFromTemplate({
  required BuildContext context,
  required PostTemplate template,
  String? parentID,
  Iterable<String> ensureCellGroupIDs = const [],
}) async {
  final appContext = Provider.of<AppContext>(context, listen: false);

  final shouldPickDate = template.startTime != null ||
      template.defaultDaysOfWeek.isNotEmpty ||
      template.schedulePresets.any((preset) => preset.startTime != null);
  DateTime? selectedDate;
  if (shouldPickDate) {
    selectedDate = await _selectDate(
      context,
      preferredDaysOfWeek: template.defaultDaysOfWeek,
    );
    if (selectedDate == null || !context.mounted) return null;
  }

  final l10n = AppLocalizations.of(context)!;
  SchedulePreset? schedulePreset;
  if (template.schedulePresets.length > 1) {
    schedulePreset = await showSchedulePresetPicker(
      context: context,
      presets: template.schedulePresets,
      title: l10n.schedulePresetPickerTitle,
      subtitle: l10n.schedulePresetPickerCreateSubtitle,
    );
    if (schedulePreset == null || !context.mounted) return null;
  }

  ExpectedAttendancePreset? expectedAttendancePreset;
  if (template.expectedAttendancePresets.length > 1) {
    expectedAttendancePreset = await showExpectedAttendancePresetPicker(
      context: context,
      presets: template.expectedAttendancePresets,
      title: l10n.expectedPresetPickerTitle,
      subtitle: l10n.expectedPresetPickerCreateSubtitle,
    );
    if (expectedAttendancePreset == null || !context.mounted) return null;
  }

  final eventContext = PostTemplateMapper.mapTemplateToEventContext(
    template: template,
    currentUserID: appContext.currentUser.id,
    parentID: parentID,
    allUsers: appContext.allUsers,
    schedulePreset: schedulePreset,
    expectedAttendancePreset: expectedAttendancePreset,
  );
  eventContext.applyCellGroupIDs(
    CellGroupMeetingSetup.cellGroupIdsForNewMeeting(
      templateCellGroupIDs: eventContext.head.cellGroupIDs,
      extraCellGroupIDs: ensureCellGroupIDs,
    ),
  );

  if (selectedDate != null) {
    PostTemplateMapper.adjustEventProgramToDate(eventContext, selectedDate);
  }
  if (!context.mounted) return null;
  return eventContext;
}

Future<DateTime?> _selectDate(
  final BuildContext context, {
  final List<int> preferredDaysOfWeek = const [],
}) async {
  final now = DateTime.now();
  final firstDate = now.subtract(const Duration(days: 30));
  final lastDate = now.add(const Duration(days: 60));
  var initialDate =
      nextDateForDaysOfWeek(daysOfWeek: preferredDaysOfWeek, now: now) ?? now;
  if (initialDate.isBefore(firstDate)) initialDate = firstDate;
  if (initialDate.isAfter(lastDate)) initialDate = lastDate;
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
  );
}
