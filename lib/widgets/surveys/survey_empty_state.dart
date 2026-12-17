import 'package:flutter/material.dart';

import '../common/app_empty_state.dart';

/// Circular icon wash, title, and body used by empty survey lists.
class SurveyEmptyState extends StatelessWidget {
  const SurveyEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: icon,
      title: title,
      body: body,
      action: action,
    );
  }
}
