import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/app.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/platform/capabilities.dart';
import 'package:zxscanner/platform/code_files.dart';
import 'package:zxscanner/platform/code_maker.dart';
import 'package:zxscanner/platform/code_readers.dart';
import 'package:zxscanner/platform/desktop_menu.dart';
import 'package:zxscanner/platform/device_lock.dart';
import 'package:zxscanner/platform/entry_links.dart';
import 'package:zxscanner/platform/home_widgets.dart';
import 'package:zxscanner/platform/import_sources.dart';
import 'package:zxscanner/platform/location.dart';
import 'package:zxscanner/platform/login_item.dart';
import 'package:zxscanner/platform/pdf_font.dart';
import 'package:zxscanner/platform/permissions.dart';
import 'package:zxscanner/platform/scan_caller.dart';
import 'package:zxscanner/platform/scanners.dart';
import 'package:zxscanner/platform/screen_area.dart';
import 'package:zxscanner/platform/screen_brightness.dart';
import 'package:zxscanner/platform/secret_store.dart';
import 'package:zxscanner/platform/shared_files.dart';
import 'package:zxscanner/platform/sync/sync_services.dart';
import 'package:zxscanner/platform/system_actions.dart';
import 'package:zxscanner/platform/system_search.dart';

import '../data/support.dart';
import 'fake_capabilities.dart';
import 'fake_code_files.dart';
import 'fake_code_maker.dart';
import 'fake_device_lock.dart';
import 'fake_import.dart';
import 'fake_location.dart';
import 'fake_pdf_font.dart';
import 'fake_permissions.dart';
import 'fake_scanners.dart';
import 'fake_screen_brightness.dart';
import 'fake_system_actions.dart';
import 'memory_secret_store.dart';

/// A phone window in logical pixels.
const Size phoneSize = Size(390, 844);

/// A desktop window in logical pixels.
const Size desktopSize = Size(1280, 800);

/// Pumps the whole app in a window of [size] on fake platform services and
/// returns its provider container. Onboarding is done unless [onboarded] is
/// false.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  Size size = phoneSize,
  Capabilities? capabilities,
  Scanners? scanners,
  SystemActions? system,
  CodeReaders? readers,
  ImportSources? sources,
  TakeShared? shared,
  ScreenArea? screenArea,
  DesktopMenu? desktopMenu,
  LoginItem? loginItem,
  Location? location,
  Permissions? permissions,
  bool onboarded = true,
  CodeMaker? maker,
  CodeFiles? files,
  ScreenBrightness? brightness,
  EntryLinks? links,
  ScanCaller? caller,
  DeviceLock? deviceLock,
  SyncServices? sync,
  HomeWidgets? homeWidgets,
  SystemSearch? search,
  PdfFontSource? pdfFont,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final AppDatabase db = testDatabase();
  addTearDown(db.close);
  final ProviderContainer container = ProviderContainer.test(
    overrides: <Override>[
      databaseProvider.overrideWithValue(db),
      capabilitiesProvider.overrideWithValue(
        capabilities ?? FakeCapabilities(),
      ),
      scannersProvider.overrideWithValue(scanners ?? FakeScanners()),
      systemActionsProvider.overrideWithValue(system ?? FakeSystemActions()),
      codeReadersProvider.overrideWithValue(readers ?? FakeCodeReaders()),
      importSourcesProvider.overrideWithValue(sources ?? FakeImportSources()),
      screenAreaProvider.overrideWithValue(screenArea ?? FakeScreenArea()),
      desktopMenuProvider.overrideWithValue(
        desktopMenu ?? const NoDesktopMenu(),
      ),
      loginItemProvider.overrideWithValue(loginItem ?? const NoLoginItem()),
      sharedFilesProvider.overrideWithValue(
        shared ?? () async => const <ImportFile>[],
      ),
      locationProvider.overrideWithValue(location ?? FakeLocation()),
      permissionsProvider.overrideWithValue(permissions ?? FakePermissions()),
      codeMakerProvider.overrideWithValue(maker ?? FakeCodeMaker()),
      codeFilesProvider.overrideWithValue(files ?? FakeCodeFiles()),
      screenBrightnessProvider.overrideWithValue(
        brightness ?? FakeScreenBrightness(),
      ),
      entryLinksProvider.overrideWithValue(links ?? const NoEntryLinks()),
      scanCallerProvider.overrideWithValue(caller ?? const NoScanCaller()),
      deviceLockProvider.overrideWithValue(deviceLock ?? FakeDeviceLock()),
      if (sync != null) syncServicesProvider.overrideWithValue(sync),
      secretStoreProvider.overrideWithValue(MemorySecretStore()),
      homeWidgetsProvider.overrideWithValue(
        homeWidgets ?? const NoHomeWidgets(),
      ),
      systemSearchProvider.overrideWithValue(search ?? const NoSystemSearch()),
      pdfFontSourceProvider.overrideWithValue(pdfFont ?? FakePdfFontSource()),
      pdfFontStoreProvider.overrideWithValue(MemoryPdfFontStore()),
    ],
  );
  if (onboarded) {
    container.read(onboardedProvider.notifier).finish();
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ZxScannerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// A [ScreenArea] that gives [next], or throws [ScreenAreaUnavailable]
/// when [available] is off.
class FakeScreenArea implements ScreenArea {
  FakeScreenArea({this.next, this.available = true});

  Uint8List? next;
  bool available;

  /// How many times an area was asked for.
  int picks = 0;

  @override
  Future<Uint8List?> pick() async {
    picks++;
    if (!available) {
      throw const ScreenAreaUnavailable();
    }
    return next;
  }
}
