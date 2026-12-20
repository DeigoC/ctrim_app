import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/user.dart';
import 'app_context.dart';
import 'catalog/user_tag_helpers.dart';
import '../widgets/common/app_dialog.dart';
import '../widgets/common/load_error_report.dart';
import '../widgets/common/load_progress_body.dart';
import 'load_error_guidance.dart';
import '../widgets/user_avatar.dart';
import '../widgets/catalog/user_tag_chip.dart';
import 'responsive_layout.dart';

/// Reports determinate load progress for stepped dialogs.
typedef LoadProgressReporter = void Function({
  required int completed,
  required int total,
  required String message,
});

/// Modern dialog manager with Material 3 design patterns
/// Used to show consistent dialogs throughout the app
class DialogManager {
  /// Shows a modern user profile dialog with Material 3 design
  static void showUserProfile({
    required User selectedUser,
    required BuildContext context,
    bool currentUserAdmin = false,
  }) {
    Widget buildVerticalUserViewer(User selectedUser) {
      final theme = Theme.of(context);
      final colorScheme = theme.colorScheme;
      final appContext = Provider.of<AppContext>(context, listen: false);
      final userTags = UserTagHelpers.tagsForUser(
        user: selectedUser,
        allTags: appContext.allTags,
        visibleToGuestsOnly: appContext.isCurrentUserGuest,
      );

      return Container(
        constraints: const BoxConstraints(
          maxWidth: ResponsiveLayout.dialogMaxWidth,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 24),
            // Hero animation for avatar
            Hero(
              tag: 'user_avatar_${selectedUser.id}',
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.shadow.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: MyUserAvatar(
                  selectedUser,
                  radius: ResponsiveLayout.dialogAvatarRadius(
                    MediaQuery.sizeOf(context).width,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // User name with better typography
            Text(
              currentUserAdmin
                  ? '${selectedUser.fullname} (${selectedUser.id})'
                  : selectedUser.fullname,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            // Location with admin badge
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  selectedUser.location,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (selectedUser.isAreaAdmin) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Admin',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (userTags.isNotEmpty) ...[
              const SizedBox(height: 12),
              UserTagChipRow(tags: userTags, alignment: WrapAlignment.center),
            ],
            const SizedBox(height: 24),
          ],
        ),
      );
    }

    Widget buildHorizontalUserViewer(User selectedUser) {
      final theme = Theme.of(context);
      final colorScheme = theme.colorScheme;
      final appContext = Provider.of<AppContext>(context, listen: false);
      final userTags = UserTagHelpers.tagsForUser(
        user: selectedUser,
        allTags: appContext.allTags,
        visibleToGuestsOnly: appContext.isCurrentUserGuest,
      );

      return Container(
        constraints: BoxConstraints(
          maxWidth: ResponsiveLayout.reviewDialogMaxWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(width: 24),
            // Avatar with hero animation
            Hero(
              tag: 'user_avatar_${selectedUser.id}',
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.shadow.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: MyUserAvatar(
                  selectedUser,
                  radius: ResponsiveLayout.dialogAvatarRadiusFromHeight(
                    MediaQuery.sizeOf(context).height,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 24),
            // User info column
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentUserAdmin
                        ? '${selectedUser.fullname} (${selectedUser.id})'
                        : selectedUser.fullname,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        selectedUser.location,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (selectedUser.isAreaAdmin) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Admin',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (userTags.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    UserTagChipRow(tags: userTags),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 24),
          ],
        ),
      );
    }

    showDialog(
      context: context,
      builder: (context) => OrientationBuilder(
        builder: (context, orientation) {
          return AppDialog(
            maxWidth: ResponsiveLayout.reviewDialogMaxWidth,
            child: orientation == Orientation.portrait
                ? buildVerticalUserViewer(selectedUser)
                : buildHorizontalUserViewer(selectedUser),
          );
        },
      ),
    );
  }

  /// Shows a modern confirmation dialog for discarding changes
  static Future<bool> discardChanges({required BuildContext context}) async {
    HapticFeedback.lightImpact(); // Haptic feedback for better UX

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AppDialog(
          icon: Icons.warning_rounded,
          isError: true,
          title: 'Discard Changes?',
          message:
              'All unsaved changes will be lost. This action cannot be undone.',
          actions: AppDialogActions(
            onCancel: () => Navigator.of(context).pop(false),
            cancelLabel: 'Keep Editing',
            onConfirm: () => Navigator.of(context).pop(true),
            confirmLabel: 'Discard',
            isDestructive: true,
          ),
        );
      },
    );

    return result ?? false;
  }

  /// Shows a modern confirmation dialog with customizable content and actions
  /// Ask whether an overlapping add/edit should push later running-order items.
  ///
  /// Returns `false` (keep times) or `true` (shift). Null if the user cancels.
  /// Keep times is the default visual choice — the schedule already allows
  /// parallel items.
  static Future<bool?> askShiftFollowingScheduleItems({
    required BuildContext context,
    required int affectedCount,
    Duration? shiftBy,
  }) async {
    HapticFeedback.lightImpact();
    final String itemLabel =
        affectedCount == 1 ? '1 later item' : '$affectedCount later items';
    final int minutes = shiftBy?.inMinutes ?? 0;
    final String pushSubtitle = minutes > 0
        ? 'Move $itemLabel back $minutes minutes to make room.'
        : 'Move $itemLabel later to make room.';

    return showDialog<bool>(
      context: context,
      builder: (context) {
        return AppDialog(
          icon: Icons.schedule,
          title: 'Keep other times?',
          messageAlign: TextAlign.center,
          message:
              'This slot overlaps items already on the schedule. Other items '
              'can stay put, or later items can move to make room.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ScheduleTimingChoiceCard(
                icon: Icons.call_split,
                title: 'Keep times',
                subtitle:
                    'Recommended. Other items stay put. This can run at the '
                    'same time.',
                emphasized: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
              const SizedBox(height: 8),
              _ScheduleTimingChoiceCard(
                icon: Icons.low_priority,
                title: 'Push later items',
                subtitle: pushSubtitle,
                emphasized: false,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
          actions: AppDialogActions(
            onCancel: () => Navigator.of(context).pop(),
            cancelLabel: 'Cancel',
          ),
        );
      },
    );
  }

  /// After a new schedule item is saved, offer to start the next one at its finish.
  ///
  /// Returns true when the user wants another item. False means they are done,
  /// including dismissing the dialog. The item already saved stays either way.
  static Future<bool> askAddNextScheduleItem({
    required BuildContext context,
    required String finishTimeLabel,
  }) {
    return showConfirmationDialog(
      context: context,
      title: 'Add the next item?',
      content:
          'This item finishes at $finishTimeLabel. The next one can start then.',
      confirmText: 'Add next',
      cancelText: 'Done',
      icon: Icons.playlist_add,
    );
  }

  /// Ask whether a new event start should slide the whole running order.
  ///
  /// Returns `true` (move every timed item by [shiftBy]), `false` (leave them),
  /// or null if the user cancels the time change.
  static Future<bool?> askShiftScheduleWithEventStart({
    required BuildContext context,
    required int roleCount,
    required Duration shiftBy,
    required String newStartLabel,
  }) async {
    HapticFeedback.lightImpact();
    final String itemLabel =
        roleCount == 1 ? '1 schedule item' : '$roleCount schedule items';
    final String phrase = _scheduleShiftPhrase(shiftBy);

    return showDialog<bool>(
      context: context,
      builder: (context) {
        return AppDialog(
          icon: Icons.schedule,
          title: 'Move the schedule?',
          messageAlign: TextAlign.center,
          message:
              'The start time is now $newStartLabel. Schedule items can move '
              'with it, or stay at their current times.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ScheduleTimingChoiceCard(
                icon: Icons.low_priority,
                title: 'Move with the start',
                subtitle: 'Shift $itemLabel $phrase, keeping the same gaps.',
                emphasized: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: 8),
              _ScheduleTimingChoiceCard(
                icon: Icons.event_available,
                title: 'Keep current times',
                subtitle: 'Schedule items stay at their current times.',
                emphasized: false,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
          actions: AppDialogActions(
            onCancel: () => Navigator.of(context).pop(),
            cancelLabel: 'Cancel',
          ),
        );
      },
    );
  }

  static Future<bool> showConfirmationDialog({
    required BuildContext context,
    required String title,
    required String content,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool barrierDismissible = true,
    IconData? icon,
    bool isDestructive = false,
  }) async {
    HapticFeedback.lightImpact();

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) {
        return AppDialog(
          icon: icon ??
              (isDestructive ? Icons.warning_rounded : Icons.help_outline),
          isError: isDestructive,
          title: title,
          message: content,
          actions: AppDialogActions(
            onCancel: () => Navigator.of(context).pop(false),
            cancelLabel: cancelText,
            onConfirm: () => Navigator.of(context).pop(true),
            confirmLabel: confirmText,
            isDestructive: isDestructive,
          ),
        );
      },
    );

    return result ?? false;
  }

  /// Shows a modern alert dialog with better typography and styling
  /// Simple alert. Bullet / numbered helper copy is left-aligned with a hanging
  /// indent via [AppDialog] — keep `•` / `1.` lines in [content] as today.
  static Future<void> showAlertDialog({
    required BuildContext context,
    required String title,
    required String content,
    String closeText = 'Got it',
    bool barrierDismissible = true,
    IconData? icon,
    bool isError = false,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) {
        return AppDialog(
          icon: icon ?? (isError ? Icons.error_outline : Icons.info_outline),
          isError: isError,
          title: title,
          message: content,
          actions: AppDialogActions(
            onConfirm: () => Navigator.of(context).pop(),
            confirmLabel: closeText,
          ),
        );
      },
    );
  }

  /// Prefer [runWithProgressDialog] for async work so failures are not stuck.
  static void showProgressDialog({
    required BuildContext context,
    required String title,
    String? subtitle,
  }) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return _ProgressDialogBody(title: title, subtitle: subtitle);
      },
    );
  }

  /// Shows a non-dismissible progress dialog, runs [action], then:
  /// - on success: dismisses and returns `true`
  /// - on error: swaps to an error message with [closeLabel]; returns `false`
  ///   after the user closes
  static Future<bool> runWithProgressDialog({
    required BuildContext context,
    required String title,
    required Future<void> Function() action,
    String? subtitle,
    String errorTitle = 'Something went wrong',
    String Function(Object error)? errorDescription,
    String closeLabel = 'Close',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _ProgressTaskDialog(
          title: title,
          subtitle: subtitle,
          action: (_) => action(),
          errorTitle: errorTitle,
          errorDescription: errorDescription ?? defaultErrorDescription,
          closeLabel: closeLabel,
        );
      },
    );
    return result ?? false;
  }

  /// Like [runWithProgressDialog], but shows a determinate bar and step labels
  /// (same pattern as post / template load progress). Call [LoadProgressReporter]
  /// from [action] as work advances.
  static Future<bool> runWithSteppedProgressDialog({
    required BuildContext context,
    required String title,
    required Future<void> Function(LoadProgressReporter onProgress) action,
    String initialMessage = 'Please wait…',
    String errorTitle = 'Something went wrong',
    String Function(Object error)? errorDescription,
    String closeLabel = 'Close',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _ProgressTaskDialog(
          title: title,
          subtitle: initialMessage,
          action: action,
          errorTitle: errorTitle,
          errorDescription: errorDescription ?? defaultErrorDescription,
          closeLabel: closeLabel,
          stepped: true,
        );
      },
    );
    return result ?? false;
  }

  static String defaultErrorDescription(Object error) {
    var message = error.toString().trim();
    const prefixes = ['Exception: ', 'Error: ', 'FirebaseException: '];
    for (final prefix in prefixes) {
      if (message.startsWith(prefix)) {
        message = message.substring(prefix.length).trim();
        break;
      }
    }
    if (message.isEmpty) {
      return 'An unexpected error occurred. You can close this and try again.';
    }
    return message;
  }

  /// Shows a modern snackbar with better styling (bonus utility)
  static void showSnackBar({
    required BuildContext context,
    required String message,
    String? actionLabel,
    VoidCallback? onActionPressed,
    bool isError = false,
    Duration duration = const Duration(seconds: 4),
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? colorScheme.onError : colorScheme.onInverseSurface,
          ),
        ),
        backgroundColor:
            isError ? colorScheme.error : colorScheme.inverseSurface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: duration,
        action: actionLabel != null && onActionPressed != null
            ? SnackBarAction(
                label: actionLabel,
                textColor:
                    isError ? colorScheme.onError : colorScheme.inversePrimary,
                onPressed: onActionPressed,
              )
            : null,
      ),
    );
  }
}

class _ProgressDialogBody extends StatelessWidget {
  const _ProgressDialogBody({
    required this.title,
    this.subtitle,
    this.completedSteps = 0,
    this.totalSteps = 0,
    this.stepped = false,
  });

  final String title;
  final String? subtitle;
  final int completedSteps;
  final int totalSteps;
  final bool stepped;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppDialog(
      icon: stepped ? null : Icons.hourglass_top_outlined,
      title: title,
      child: stepped
          ? LoadProgressBody(
              message: subtitle ?? 'Please wait…',
              completedSteps: completedSteps,
              totalSteps: totalSteps,
              padding: EdgeInsets.zero,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  strokeWidth: 3,
                  color: colorScheme.primary,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
    );
  }
}

class _ProgressErrorBody extends StatelessWidget {
  const _ProgressErrorBody({
    required this.title,
    required this.description,
    required this.error,
    required this.closeLabel,
    required this.onClose,
  });

  final String title;
  final String description;
  final Object error;
  final String closeLabel;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: Icons.error_outline,
      isError: true,
      title: title,
      message: description,
      actions: AppDialogActions(
        onConfirm: onClose,
        confirmLabel: closeLabel,
      ),
      child: LoadErrorReport(
        error: error,
        compact: true,
      ),
    );
  }
}

class _ProgressTaskDialog extends StatefulWidget {
  const _ProgressTaskDialog({
    required this.title,
    required this.action,
    required this.errorTitle,
    required this.errorDescription,
    required this.closeLabel,
    this.subtitle,
    this.stepped = false,
  });

  final String title;
  final String? subtitle;
  final Future<void> Function(LoadProgressReporter onProgress) action;
  final String errorTitle;
  final String Function(Object error) errorDescription;
  final String closeLabel;
  final bool stepped;

  @override
  State<_ProgressTaskDialog> createState() => _ProgressTaskDialogState();
}

class _ProgressTaskDialogState extends State<_ProgressTaskDialog> {
  Object? _error;
  late String _message;
  int _completedSteps = 0;
  int _totalSteps = 0;

  @override
  void initState() {
    super.initState();
    _message = widget.subtitle ?? 'Please wait…';
    _run();
  }

  void _onProgress({
    required int completed,
    required int total,
    required String message,
  }) {
    if (!mounted) return;
    setState(() {
      _completedSteps = completed;
      _totalSteps = total;
      _message = message;
    });
  }

  Future<void> _run() async {
    try {
      await widget.action(_onProgress);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e, st) {
      debugPrint('runWithProgressDialog failed: $e\n$st');
      if (!mounted) return;
      setState(() => _error = LoadFailure.capture(e, st));
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) {
      return _ProgressErrorBody(
        title: widget.errorTitle,
        description: widget.errorDescription(LoadFailure.unwrap(error)),
        error: error,
        closeLabel: widget.closeLabel,
        onClose: () => Navigator.of(context).pop(false),
      );
    }
    return _ProgressDialogBody(
      title: widget.title,
      subtitle: _message,
      completedSteps: _completedSteps,
      totalSteps: _totalSteps,
      stepped: widget.stepped,
    );
  }
}

/// One option in [DialogManager.askShiftFollowingScheduleItems].
String _scheduleShiftPhrase(Duration shiftBy) {
  final int minutes = shiftBy.inMinutes.abs();
  final String direction = shiftBy.isNegative ? 'earlier' : 'later';
  if (minutes >= 60 && minutes % 60 == 0) {
    final int hours = minutes ~/ 60;
    final String unit = hours == 1 ? 'hour' : 'hours';
    return '$hours $unit $direction';
  }
  if (minutes > 60) {
    final int hours = minutes ~/ 60;
    final int remainder = minutes % 60;
    final String hourUnit = hours == 1 ? 'hour' : 'hours';
    final String minuteUnit = remainder == 1 ? 'minute' : 'minutes';
    return '$hours $hourUnit $remainder $minuteUnit $direction';
  }
  final String unit = minutes == 1 ? 'minute' : 'minutes';
  return '$minutes $unit $direction';
}

class _ScheduleTimingChoiceCard extends StatelessWidget {
  const _ScheduleTimingChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.emphasized,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool emphasized;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final background = emphasized
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
    final titleColor =
        emphasized ? colorScheme.onPrimaryContainer : colorScheme.onSurface;
    final subtitleColor = emphasized
        ? colorScheme.onPrimaryContainer.withValues(alpha: 0.86)
        : colorScheme.onSurfaceVariant;
    final border =
        emphasized ? colorScheme.primary : colorScheme.outlineVariant;

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: titleColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: subtitleColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
