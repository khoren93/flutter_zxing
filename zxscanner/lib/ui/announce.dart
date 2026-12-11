import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// Has screen readers say [message] now, politely: what was found when
/// it appears without moving the focus.
void announce(BuildContext context, String message) => unawaited(
  SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  ),
);
