import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import 'screens.dart';

/// The failures that cannot hold for a good reason.
bool excepted(AuditScreen screen, String failure) =>
    // The test's stand-in for the camera picture writes its name on it.
    (screen.camera && failure.contains('label: "camera preview"')) ||
    // On a phone the heading of By format, low on the Create tab, starts
    // under the translucent tab bar: its contrast is measured through it.
    (screen.name == 'create' &&
        failure.contains('label: "BY FORMAT"') &&
        failure.contains('contrast ratio')) ||
    // Selectable text, such as a link's address, is text and not a control:
    // its long press only starts a selection (WCAG 2.5.8 leaves targets in
    // text out).
    (failure.contains('isReadOnly') &&
        failure.contains('isTextField') &&
        failure.contains('expected tap target size'));

/// A control, a field or a heading whose semantics joined a node as big as
/// the window: a screen reader then reads the whole page as that control.
class PageSizedControlGuideline extends AccessibilityGuideline {
  const PageSizedControlGuideline();

  @override
  String get description => 'Controls are nodes of their own';

  @override
  Evaluation evaluate(WidgetTester tester) {
    Evaluation result = const Evaluation.pass();
    for (final RenderView view in tester.binding.renderViews) {
      final Size window = view.size;
      void visit(SemanticsNode node) {
        final SemanticsData data = node.getSemanticsData();
        final bool control =
            data.flagsCollection.isTextField ||
            data.flagsCollection.isHeader ||
            data.flagsCollection.isButton ||
            data.hasAction(SemanticsAction.tap);
        if (control &&
            node.rect.width >= window.width * 0.9 &&
            node.rect.height >= window.height * 0.9) {
          result += Evaluation.fail(
            '$node: a control as big as the page, "${data.label}"',
          );
        }
        node.visitChildren((SemanticsNode child) {
          visit(child);
          return true;
        });
      }

      visit(view.owner!.semanticsOwner!.rootSemanticsNode!);
    }
    return result;
  }
}

/// Flutter's accessibility guidelines on every main screen, on a phone and
/// a desktop, light and dark.
void main() {
  const Map<String, Size> sizes = <String, Size>{
    'phone': phoneSize,
    'desktop': desktopSize,
  };
  for (final AuditScreen screen in auditScreens) {
    for (final MapEntry<String, Size> size in sizes.entries) {
      for (final bool dark in <bool>[false, true]) {
        testWidgets('${screen.name}, ${size.key}, ${dark ? 'dark' : 'light'}', (
          WidgetTester tester,
        ) async {
          final SemanticsHandle semantics = tester.ensureSemantics();
          await openScreen(tester, screen, size: size.value, dark: dark);
          final List<String> failures = <String>[];
          for (final AccessibilityGuideline guideline
              in <AccessibilityGuideline>[
                androidTapTargetGuideline,
                iOSTapTargetGuideline,
                labeledTapTargetGuideline,
                textContrastGuideline,
                const PageSizedControlGuideline(),
              ]) {
            final Evaluation result = await guideline.evaluate(tester);
            if (!result.passed) {
              failures.addAll(
                (result.reason ?? guideline.description)
                    .split(RegExp(r'(?=SemanticsNode#)'))
                    .map((String f) => f.trim())
                    .where((String f) => f.isNotEmpty)
                    .where((String f) => !excepted(screen, f)),
              );
            }
          }
          await endApp(tester);
          semantics.dispose();
          expect(failures, isEmpty, reason: failures.join('\n'));
        });
      }
    }
  }
}
