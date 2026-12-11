import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/history/history_state.dart';
import '../features/import/import_start.dart';
import '../platform/entry_links.dart';
import 'entry_links.dart';
import 'router.dart';

/// The link from outside whose page is on its way: the router's redirect
/// leaves it here, and [EntryHost] does the rest once the page shows.
class EntryInbox {
  EntryTarget? _pending;

  /// Told when a target is left.
  VoidCallback? onLeave;

  /// Leaves [target] for [EntryHost].
  void leave(EntryTarget target) {
    _pending = target;
    onLeave?.call();
  }

  /// The target left, once.
  EntryTarget? take() {
    final EntryTarget? target = _pending;
    _pending = null;
    return target;
  }
}

/// The app's [EntryInbox].
final Provider<EntryInbox> entryInboxProvider = Provider<EntryInbox>(
  (Ref ref) => EntryInbox(),
);

/// Opens the app's links from outside: the ones the system hands over
/// itself ([EntryLinks]) go to the router, and once a link's section shows
/// this opens its page on top, searches History or starts what it asks for,
/// such as the photo picker.
class EntryHost extends ConsumerStatefulWidget {
  const EntryHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<EntryHost> createState() => _EntryHostState();
}

class _EntryHostState extends ConsumerState<EntryHost> {
  late final GoRouter _router = ref.read(routerProvider);
  late final EntryInbox _inbox = ref.read(entryInboxProvider);
  StreamSubscription<Uri>? _links;

  @override
  void initState() {
    super.initState();
    _inbox.onLeave = _left;
    final EntryLinks links = ref.read(entryLinksProvider);
    _links = links.links.listen(_open);
    unawaited(
      links.initial().then((Uri? link) {
        if (link != null) {
          _open(link);
        }
      }),
    );
  }

  @override
  void dispose() {
    _inbox.onLeave = null;
    unawaited(_links?.cancel());
    super.dispose();
  }

  void _open(Uri link) {
    if (mounted) {
      _router.go(link.toString());
    }
  }

  /// A link was routed: the rest follows once its section shows. The
  /// router may be in the middle of a build, so not now.
  void _left() {
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => _arrive())
      ..ensureVisualUpdate();
  }

  void _arrive() {
    if (!mounted) {
      return;
    }
    final EntryTarget? target = _inbox.take();
    if (target == null) {
      return;
    }
    if (target.search case final String words) {
      ref.read(historyQueryProvider.notifier).set(HistoryQuery(text: words));
    }
    if (target.push case final String page) {
      unawaited(_router.push(page));
    }
    if (target.action case final EntryAction action) {
      // The root navigator's place: under the router and the messenger.
      final BuildContext? context =
          _router.routerDelegate.navigatorKey.currentContext;
      if (context != null) {
        unawaited(switch (action) {
          EntryAction.photos => photosImport(context, ref),
          EntryAction.files => filesImport(context, ref),
          EntryAction.paste => pasteImport(context, ref),
          EntryAction.screenArea => screenAreaImport(context, ref),
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
