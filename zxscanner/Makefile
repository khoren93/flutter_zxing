# Shortcuts for the tasks of the app. From the root of the repository:
# `make zxscanner-<target>`.
#
# The app has no CI: these checks run here, before a commit.

.DEFAULT_GOAL := help

.PHONY: help check generated test integration screens readme-shots generate migrations web-db web-engine web-check web-pwa-check \
	icons devices run run-web build-android build-aab build-ios build-macos build-web \
	build-windows build-linux msix flatpak snap

DEVICE ?=
MODE ?= debug
ARGS ?=

# Location is asked only While In Use: this leaves out of geolocator's Swift
# package the request for Always, which App Store Connect warns about when
# the Info.plist has no purpose string for it. Archives made by hand need it
# in their environment too.
export BYPASS_PERMISSION_LOCATION_ALWAYS := 1

# The files made by `flutter gen-l10n` and build_runner, kept in git.
GENERATED = lib/l10n/app_localizations*.dart lib/data/db/*.g.dart

help:
	@echo "make check        Everything before a commit: no paths into the local plans"
	@echo "                  folder, the store texts' lengths, the locked packages,"
	@echo "                  format, generated code up to date, analysis, tests"
	@echo "make test         The tests"
	@echo "make integration  On DEVICE (or the one flutter picks): reading pictures"
	@echo "                  and PDFs with the real engine and pdfrx"
	@echo "make screens      Render the screens into build/screens/ to compare with"
	@echo "                  the design canvas (real fonts; not kept in git)"
	@echo "make readme-shots The five screens of the README into build/readme/; the"
	@echo "                  site serves them from its release (not kept in git)"
	@echo "make generate     The texts from lib/l10n/*.arb and the database code from"
	@echo "                  its tables, after changing either"
	@echo "make migrations   After raising schemaVersion: save the new schema into"
	@echo "                  drift_schemas/ and write the migration tests' helpers"
	@echo "make web-db       Download sqlite3.wasm and drift_worker.js into web/ (the"
	@echo "                  versions pubspec.lock names; not kept in git)"
	@echo "make web-engine   Build the library's WebAssembly engine (the app uses the"
	@echo "                  library of this repository, whose engine is not in git)"
	@echo "make web-check    The database in Chrome, Firefox and Safari, with and"
	@echo "                  without cross-origin isolation"
	@echo "make web-pwa-check"
	@echo "                  The web build in Chrome: it starts offline, and a shared"
	@echo "                  picture is read (Web Share Target)"
	@echo "make icons        Redraw the app icon on every platform (needs Chrome, Pillow)"
	@echo ""
	@echo "make devices      List the connected devices"
	@echo "make run          Run on DEVICE, or let flutter pick or ask"
	@echo "make run-web      Run in Chrome"
	@echo "make build-<platform>"
	@echo "                  Build for android (APK), ios (unsigned), macos, web,"
	@echo "                  windows or linux"
	@echo "make build-aab    The bundle for Google Play, signed with the upload key"
	@echo "                  (ZXS_ANDROID_KEY_PROPERTIES = path of its key.properties;"
	@echo "                  ZXS_GOOGLE_WEB_CLIENT_JSON = the Web OAuth client's JSON,"
	@echo "                  for sync with Google Drive)"
	@echo ""
	@echo "make msix         The Windows package with its tiles, on Windows (ARGS=--store"
	@echo "                  for the Microsoft Store)"
	@echo "make flatpak      The Flatpak, on Linux (needs flatpak-builder)"
	@echo "make snap         The Snap, on Linux (needs snapcraft)"
	@echo ""
	@echo "  DEVICE=<id>     The device for make run"
	@echo "  MODE=release    debug (default for run), profile or release (default"
	@echo "                  for builds)"
	@echo "  ARGS=...        More flags for flutter run or flutter build"

check:
	../tool/check_local_refs.sh
	python3 tool/check_store_texts.py
	flutter pub get --enforce-lockfile
	dart format --output=none --set-exit-if-changed .
	@$(MAKE) --no-print-directory generated
	flutter analyze
	flutter test

# Regenerates the code and fails if that changed it: the ARB files or the
# tables were edited without `make generate`.
generated:
	@before=$$(cat $(GENERATED) | shasum); \
	$(MAKE) --no-print-directory generate >/dev/null; \
	after=$$(cat $(GENERATED) | shasum); \
	if [ "$$before" != "$$after" ]; then \
	  echo "The generated code was out of date and has been regenerated: review and commit it."; \
	  exit 1; \
	fi; \
	echo "The generated code is up to date."

test:
	flutter test

integration:
	flutter test integration_test $(if $(DEVICE),-d $(DEVICE))

screens:
	flutter test test_screens --update-goldens

readme-shots:
	SHOTS="$(CURDIR)/build/readme" \
		flutter test test_screens/readme_shots_test.dart --update-goldens

generate:
	flutter gen-l10n
	dart run build_runner build

migrations:
	dart run drift_dev make-migrations

web-db:
	tool/web_db_assets.sh

# The app depends on the library of this repository by path, and the
# library's WebAssembly engine is not committed: build it once.
web-engine:
	@$(MAKE) --no-print-directory -C .. web-engine

web-check:
	tool/web_db_check.sh

# With BASE_HREF=/flutter_zxing/zxscanner/, the build the site serves, checked
# from its folder.
web-pwa-check: build-web
	cd ../tool && npm ci --silent
	BASE_HREF=$(or $(BASE_HREF),/) node tool/web_pwa_check.mjs build/web ../third_party/zxing-cpp/test/samples/qrcode-1/1.png

icons:
	python3 tool/icons.py

devices:
	flutter devices

run:
	flutter run $(if $(DEVICE),-d "$(DEVICE)",) --$(MODE) $(ARGS)

run-web: web-db web-engine
	flutter run -d chrome --$(MODE) $(ARGS)

# Builds are release unless MODE is given on the command line.
BUILD_MODE = --$(if $(filter command line,$(origin MODE)),$(MODE),release)

# Sync with Google Drive on Android and the web needs the id of the "Web
# application" OAuth client: ZXS_GOOGLE_WEB_CLIENT_JSON names the JSON file
# Google Cloud gives for it, kept outside the repository. Only its client_id
# goes into the build.
GOOGLE_DEFINES = $(if $(ZXS_GOOGLE_WEB_CLIENT_JSON),--dart-define=ZXS_GOOGLE_CLIENT_ID_WEB=$(shell python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1]))["web"]["client_id"])' "$(ZXS_GOOGLE_WEB_CLIENT_JSON)"))

build-android:
	flutter build apk $(BUILD_MODE) $(GOOGLE_DEFINES) $(ARGS)

# The bundle for Google Play, signed with the upload key that
# ZXS_ANDROID_KEY_PROPERTIES names (see android/app/build.gradle.kts).
build-aab:
	@test -n "$$ZXS_ANDROID_KEY_PROPERTIES" || { echo "Set ZXS_ANDROID_KEY_PROPERTIES to the upload key's key.properties"; exit 1; }
	flutter build appbundle $(BUILD_MODE) $(GOOGLE_DEFINES) $(ARGS)

build-ios:
	flutter build ios --no-codesign $(BUILD_MODE) $(ARGS)

build-macos:
	flutter build macos $(BUILD_MODE) $(ARGS)

# CanvasKit from the build, not from Google's CDN, so that the app works
# offline; then the service worker with the list of the build's files.
# BASE_HREF is the folder it is served from (the site: /flutter_zxing/zxscanner/).
build-web: web-db web-engine
	flutter build web --no-web-resources-cdn $(BUILD_MODE) $(if $(BASE_HREF),--base-href $(BASE_HREF)) $(ARGS)
	python3 tool/web_sw.py build/web

build-windows:
	flutter build windows $(BUILD_MODE) $(ARGS)

build-linux:
	flutter build linux $(BUILD_MODE) $(ARGS)

# The packages. Each builds the app for its system, so it runs only there.
# The MSIX is of the machine's architecture, as the build Flutter makes: the
# msix package looks for x64 unless told. Dart says it (Git Bash, an x64
# program, has PROCESSOR_ARCHITECTURE=AMD64 on ARM64 too).
MSIX_ARCH = $(if $(findstring windows_arm64,$(shell dart --version 2>&1)),arm64,x64)

msix:
ifeq ($(OS),Windows_NT)
	dart run msix:create --architecture $(MSIX_ARCH) $(ARGS)
else
	@echo "make msix builds on Windows only: Flutter builds the Windows app on Windows." >&2
	@exit 1
endif

flatpak:
	tool/linux_packages.sh flatpak

snap:
	tool/linux_packages.sh snap
