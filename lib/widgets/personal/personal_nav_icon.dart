import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/auth_manager.dart';
import '../../utility/app_context.dart';
import '../../utility/survey_todo_cache.dart';
import '../../utility/user_schedule_service.dart';

/// Personal tab icon. The badge is upcoming schedule posts plus surveys still
/// to submit. Hidden at zero.
class PersonalNavIcon extends StatefulWidget {
  const PersonalNavIcon({super.key, required this.icon});

  final IconData icon;

  @override
  State<PersonalNavIcon> createState() => _PersonalNavIconState();
}

class _PersonalNavIconState extends State<PersonalNavIcon> {
  int? _sessionEpoch;

  @override
  void initState() {
    super.initState();
    SurveyTodoCache.instance.addListener(_onTodoChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshTodo();
    });
  }

  @override
  void dispose() {
    SurveyTodoCache.instance.removeListener(_onTodoChanged);
    super.dispose();
  }

  void _onTodoChanged() {
    if (mounted) setState(() {});
  }

  void _refreshTodo() {
    final appContext = context.read<AppContext>();
    if (appContext.isCurrentUserGuest) {
      SurveyTodoCache.instance.clear();
      return;
    }
    if (SurveyTodoCache.debugHoldCount) return;
    final authId = AuthManager().currentAuthUIDOrNull ?? '';
    SurveyTodoCache.instance.refresh(
      authId: authId,
      userId: appContext.currentUser.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.select(
      (AppContext c) => (c.sessionEpoch, c.headsEpoch),
    );
    if (_sessionEpoch != session.$1) {
      _sessionEpoch = session.$1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshTodo();
      });
    }
    final appContext = context.read<AppContext>();
    if (appContext.isCurrentUserGuest) return Icon(widget.icon);
    final user = appContext.currentUser;
    final scheduleCount = user.roles == null
        ? 0
        : UserScheduleService.upcomingPostCount(
            user: user,
            eventHeads: appContext.eventHeads,
          );
    final count = scheduleCount + SurveyTodoCache.instance.count;
    final child = Icon(widget.icon);
    if (count == 0) return child;
    return Badge(
      label: Text('$count'),
      child: child,
    );
  }
}
