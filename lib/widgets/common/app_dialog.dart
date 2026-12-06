import 'package:flutter/material.dart';

import '../../utility/responsive_layout.dart';

/// Shared Material 3 dialog chrome: capped width, 28px corners, icon + title + actions.
///
/// Use this (or [DialogManager] helpers built on it) instead of a raw [Dialog]
/// or [AlertDialog] so desktop widths stay consistent.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.icon,
    this.title,
    this.message,
    this.messageAlign,
    this.banner,
    this.child,
    this.actions,
    this.maxWidth = ResponsiveLayout.dialogMaxWidth,
    this.isError = false,
    this.scrollable = true,
  });

  final IconData? icon;
  final String? title;
  final String? message;
  final TextAlign? messageAlign;
  final Widget? banner;
  final Widget? child;
  final Widget? actions;
  final double maxWidth;
  final bool isError;
  final bool scrollable;

  static const double cornerRadius = 28;
  static const EdgeInsets insetPadding =
      EdgeInsets.symmetric(horizontal: 24, vertical: 24);

  static ShapeBorder get shape => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cornerRadius),
      );

  static BoxConstraints boxConstraints(
    BuildContext context, {
    double maxWidth = ResponsiveLayout.dialogMaxWidth,
  }) {
    return BoxConstraints(
      maxWidth: maxWidth,
      maxHeight: MediaQuery.sizeOf(context).height * 0.85,
    );
  }

  static InputDecoration inputDecoration({
    required String label,
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
    int? maxLines,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      alignLabelWithHint: maxLines != null && maxLines > 1,
      border: const OutlineInputBorder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final structuredList =
        message != null && AppDialogMessageLayout.looksLikeList(message!);
    final align = messageAlign ??
        (structuredList
            ? TextAlign.start
            : (child == null && banner == null
                ? TextAlign.center
                : TextAlign.start));

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (icon != null) ...[
          Align(
            alignment: Alignment.center,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isError
                    ? colorScheme.errorContainer
                    : colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                color: isError
                    ? colorScheme.onErrorContainer
                    : colorScheme.onPrimaryContainer,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (title != null)
          Text(
            title!,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: isError ? colorScheme.error : null,
            ),
            textAlign: TextAlign.center,
          ),
        if (message != null) ...[
          SizedBox(height: title != null || icon != null ? 12 : 0),
          if (structuredList && messageAlign == null)
            AppDialogListMessage(message: message!)
          else
            Text(
              message!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: align,
            ),
        ],
        if (banner != null) ...[
          const SizedBox(height: 16),
          banner!,
        ],
        if (child != null) ...[
          if (icon != null ||
              title != null ||
              message != null ||
              banner != null)
            const SizedBox(height: 20),
          child!,
        ],
        if (actions != null) ...[
          const SizedBox(height: 20),
          actions!,
        ],
      ],
    );

    return Dialog(
      clipBehavior: Clip.antiAlias,
      insetPadding: insetPadding,
      shape: shape,
      child: ConstrainedBox(
        constraints: boxConstraints(context, maxWidth: maxWidth),
        child: scrollable
            ? SingleChildScrollView(
                padding:
                    EdgeInsets.fromLTRB(24, 24, 24, 16 + viewInsets.bottom),
                child: body,
              )
            : Padding(
                padding:
                    EdgeInsets.fromLTRB(24, 24, 24, 16 + viewInsets.bottom),
                child: body,
              ),
      ),
    );
  }
}

/// Parses helper-dialog copy that mixes intro lines with `•` / `1.` lists.
@visibleForTesting
abstract final class AppDialogMessageLayout {
  static final RegExp _numbered = RegExp(r'^(\d+)\.\s+(.*)$');

  static bool looksLikeList(String message) {
    for (final raw in message.split('\n')) {
      final line = raw.trimLeft();
      if (line.startsWith('•')) return true;
      if (_numbered.hasMatch(line)) return true;
    }
    return false;
  }

  static List<AppDialogMessageBlock> parse(String message) {
    final lines = message.split('\n');
    final blocks = <AppDialogMessageBlock>[];
    final paragraph = StringBuffer();

    void flushParagraph({required bool followedByList}) {
      final text = paragraph.toString().trim();
      paragraph.clear();
      if (text.isEmpty) return;
      blocks.add(
        _isSectionCandidate(text, followedByList: followedByList)
            ? AppDialogMessageBlock.section(text)
            : AppDialogMessageBlock.paragraph(text),
      );
    }

    void promoteTrailingParagraphIfSection() {
      if (blocks.isEmpty) return;
      if (blocks.last.type != AppDialogMessageKind.paragraph) return;
      final prev = blocks.last.text;
      if (_isSectionCandidate(prev, followedByList: true)) {
        blocks[blocks.length - 1] = AppDialogMessageBlock.section(prev);
      }
    }

    for (final raw in lines) {
      final trimmed = raw.trimRight().trimLeft();

      if (trimmed.isEmpty) {
        flushParagraph(followedByList: false);
        if (blocks.isNotEmpty && blocks.last.type != AppDialogMessageKind.gap) {
          blocks.add(const AppDialogMessageBlock.gap());
        }
        continue;
      }

      if (trimmed.startsWith('•')) {
        flushParagraph(followedByList: true);
        promoteTrailingParagraphIfSection();
        blocks.add(AppDialogMessageBlock.bullet(
          trimmed.replaceFirst(RegExp(r'^•\s*'), ''),
        ));
        continue;
      }

      final numbered = _numbered.firstMatch(trimmed);
      if (numbered != null) {
        flushParagraph(followedByList: true);
        promoteTrailingParagraphIfSection();
        blocks.add(AppDialogMessageBlock.numbered(
          int.parse(numbered.group(1)!),
          numbered.group(2)!,
        ));
        continue;
      }

      if (paragraph.isNotEmpty) paragraph.write(' ');
      paragraph.write(trimmed);
    }

    flushParagraph(followedByList: false);
    while (blocks.isNotEmpty && blocks.last.type == AppDialogMessageKind.gap) {
      blocks.removeLast();
    }
    return blocks;
  }

  static bool _isSectionCandidate(
    String text, {
    required bool followedByList,
  }) {
    if (!followedByList || text.isEmpty) return false;
    if (text.length > 48) return false;
    if (text.endsWith(':')) return true;
    if (text.contains('. ')) return false;
    return !text.endsWith('.');
  }
}

enum AppDialogMessageKind { paragraph, section, bullet, numbered, gap }

@visibleForTesting
class AppDialogMessageBlock {
  const AppDialogMessageBlock._(this.type, this.text, [this.number]);

  const AppDialogMessageBlock.paragraph(String text)
      : this._(AppDialogMessageKind.paragraph, text);

  const AppDialogMessageBlock.section(String text)
      : this._(AppDialogMessageKind.section, text);

  const AppDialogMessageBlock.bullet(String text)
      : this._(AppDialogMessageKind.bullet, text);

  const AppDialogMessageBlock.numbered(int number, String text)
      : this._(AppDialogMessageKind.numbered, text, number);

  const AppDialogMessageBlock.gap() : this._(AppDialogMessageKind.gap, '');

  final AppDialogMessageKind type;
  final String text;
  final int? number;
}

/// Left-aligned intro + hanging-indent bullets/numbers for helper dialogs.
class AppDialogListMessage extends StatelessWidget {
  const AppDialogListMessage({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colorScheme.onSurfaceVariant,
      height: 1.4,
    );
    final sectionStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: colorScheme.onSurface,
    );
    final markerStyle = bodyStyle?.copyWith(
      fontWeight: FontWeight.w600,
      color: colorScheme.onSurface,
    );

    final blocks = AppDialogMessageLayout.parse(message);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0 &&
              blocks[i].type != AppDialogMessageKind.gap &&
              blocks[i - 1].type != AppDialogMessageKind.gap)
            SizedBox(
              height: blocks[i].type == AppDialogMessageKind.section ||
                      blocks[i - 1].type == AppDialogMessageKind.section
                  ? 10
                  : 6,
            ),
          switch (blocks[i].type) {
            AppDialogMessageKind.gap => const SizedBox(height: 12),
            AppDialogMessageKind.paragraph => Text(
                blocks[i].text,
                style: bodyStyle,
                textAlign: TextAlign.start,
              ),
            AppDialogMessageKind.section => Text(
                blocks[i].text,
                style: sectionStyle,
                textAlign: TextAlign.start,
              ),
            AppDialogMessageKind.bullet => _DialogListRow(
                marker: '•',
                markerStyle: markerStyle,
                text: blocks[i].text,
                textStyle: bodyStyle,
              ),
            AppDialogMessageKind.numbered => _DialogListRow(
                marker: '${blocks[i].number}.',
                markerStyle: markerStyle,
                text: blocks[i].text,
                textStyle: bodyStyle,
                markerWidth: 28,
              ),
          },
        ],
      ],
    );
  }
}

class _DialogListRow extends StatelessWidget {
  const _DialogListRow({
    required this.marker,
    required this.markerStyle,
    required this.text,
    required this.textStyle,
    this.markerWidth = 18,
  });

  final String marker;
  final TextStyle? markerStyle;
  final String text;
  final TextStyle? textStyle;
  final double markerWidth;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: markerWidth,
          child: Text(marker, style: markerStyle, textAlign: TextAlign.start),
        ),
        Expanded(
          child: Text(
            text,
            style: textStyle,
            textAlign: TextAlign.start,
          ),
        ),
      ],
    );
  }
}

/// Info callout used inside [AppDialog] (bookmark notify, tips, etc.).
class AppDialogBanner extends StatelessWidget {
  const AppDialogBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: colorScheme.onSecondaryContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Standard Cancel / Confirm row for [AppDialog].
class AppDialogActions extends StatelessWidget {
  const AppDialogActions({
    super.key,
    this.onCancel,
    this.cancelLabel = 'Cancel',
    this.onConfirm,
    this.confirmLabel = 'OK',
    this.confirmIcon,
    this.confirmEnabled = true,
    this.isDestructive = false,
  });

  final VoidCallback? onCancel;
  final String cancelLabel;
  final VoidCallback? onConfirm;
  final String confirmLabel;
  final IconData? confirmIcon;
  final bool confirmEnabled;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canConfirm = confirmEnabled && onConfirm != null;

    Widget confirmButton() {
      final child = Text(confirmLabel);
      final style = isDestructive
          ? FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            )
          : null;
      if (confirmIcon != null) {
        return FilledButton.icon(
          onPressed: canConfirm ? onConfirm : null,
          style: style,
          icon: Icon(confirmIcon, size: 18),
          label: child,
        );
      }
      return FilledButton(
        onPressed: canConfirm ? onConfirm : null,
        style: style,
        child: child,
      );
    }

    if (onCancel == null) {
      return SizedBox(width: double.infinity, child: confirmButton());
    }

    if (onConfirm == null) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onCancel,
          child: Text(cancelLabel),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: TextButton(
            onPressed: onCancel,
            child: Text(cancelLabel),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: confirmButton()),
      ],
    );
  }
}
