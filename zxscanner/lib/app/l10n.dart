import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart';

/// The app's texts in the current language: `context.l10n.settings`.
extension AppTexts on BuildContext {
  /// The app's texts for this place in the tree.
  AppLocalizations get l10n => AppLocalizations.of(this);
}
