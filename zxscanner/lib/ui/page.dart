import 'package:material_ui/material_ui.dart';

import '../app/layout.dart';
import 'theme.dart';
import 'tokens.dart';

/// A section page without a camera: a large title with its actions, and
/// the content under it.
class ZxPage extends StatelessWidget {
  const ZxPage({
    required this.title,
    required this.child,
    this.actions = const <Widget>[],
    super.key,
  });

  final String title;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: isWideLayout(context) && !isShortLayout(context)
                  ? const EdgeInsets.fromLTRB(40, 36, 40, 16)
                  : const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        title,
                        style: zx.text.largeTitle.copyWith(
                          color: zx.colors.ink,
                        ),
                      ),
                    ),
                  ),
                  for (final Widget action in actions) ...<Widget>[
                    const SizedBox(width: space2),
                    action,
                  ],
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
