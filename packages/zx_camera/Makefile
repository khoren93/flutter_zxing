# Shortcuts for the tasks in this package. From the root of the repository:
# `make camera-<target>`.

.DEFAULT_GOAL := help

.PHONY: help test example-test example-pods web-test wasm core linux-test generate run perf stability package models site site-build site-shots site-check

# The sanitizers of `make core`: none, address,undefined or thread.
SANITIZE ?=
DEVICE ?=
ARGS ?=

help:
	@echo "make test       Analyze and test the Dart code, with the real core"
	@echo "make example-test"
	@echo "                Analyze the example and run its tests (CI only"
	@echo "                formats and analyzes it)"
	@echo "make example-pods"
	@echo "                Build the example for iOS and macOS through CocoaPods,"
	@echo "                in a copy with Swift Package Manager off"
	@echo "make wasm       Build what the web runs in WebAssembly (needs Emscripten)"
	@echo "make web-test   The web tests of the example in headless Chrome and Firefox,"
	@echo "                with their fake cameras: dart2js and dart2wasm"
	@echo "make core       Test the core in C, SANITIZE=address,undefined or thread"
	@echo "make linux-test The Linux plugin's own logic, without a camera (needs"
	@echo "                libjpeg, GTK and, for those of PipeWire, its headers);"
	@echo "                SANITIZE=address,undefined"
	@echo "make generate   Generate the bindings to the core and the messages to the"
	@echo "                platforms after a change of src/*.h or tool/messages.dart"
	@echo "make run        Run the example, on DEVICE=<id>; ARGS=--release and others"
	@echo "make perf       zx_camera against the camera plugin on DEVICE=<id>: the"
	@echo "                example's diagnostics PASSES times (2), medians printed"
	@echo "                and held against tool/perf_budgets.py; SET=real for the"
	@echo "                real tasks (after make models), SET=all for every test;"
	@echo "                QUICK=1 for a check between full runs: one pass of"
	@echo "                zx_camera alone, 10 s a test"
	@echo "make stability  How it holds out on DEVICE=<id>: 100 openings, 10 minutes,"
	@echo "                leaving the app, a refused camera, a hidden window, an app"
	@echo "                that exits; SCENARIOS=cycles soak leaves permission hidden exit"
	@echo "make models     The networks of the example's real tasks (faces, codes,"
	@echo "                objects), into example/assets/models/"
	@echo "make package    What pub would publish, and what it says about it: in a"
	@echo "                copy of the files, for the rules of the repository hide"
	@echo "                packages/ from pub. The package is published from there"
	@echo "make site       The documentation site (website/) at localhost:5173,"
	@echo "                with its screenshots"
	@echo "make site-build The site as Pages serves it, in website/.vitepress/dist/"
	@echo "make site-shots The screenshots of the site and the README (headless"
	@echo "                Chrome), into website/public/shots/, and the README's"
	@echo "                charts, into website/public/charts/: not committed"
	@echo "make site-check That every Dart sample of the site compiles"

test:
	flutter analyze
	flutter test

example-test:
	cd example && flutter analyze && flutter test

example-pods:
	tool/pods_build.sh

web-test:
	python3 tool/web_test.py

wasm:
	tool/build_wasm.sh

core:
	cmake -S src/test -B build/core/$(or $(SANITIZE),plain) -DSANITIZE=$(SANITIZE)
	cmake --build build/core/$(or $(SANITIZE),plain)
	ctest --test-dir build/core/$(or $(SANITIZE),plain) --output-on-failure

linux-test:
	cmake -S linux/test -B build/linux/$(or $(SANITIZE),plain) -DSANITIZE=$(SANITIZE)
	cmake --build build/linux/$(or $(SANITIZE),plain)
	ctest --test-dir build/linux/$(or $(SANITIZE),plain) --output-on-failure

generate:
	cd tool && dart pub get && dart run ffigen.dart && dart run pigeon --input messages.dart
	dart format lib

run:
	cd example && flutter run $(if $(DEVICE),-d "$(DEVICE)",) $(ARGS)

# Reports in build/perf/.
PASSES ?= $(if $(QUICK),1,2)
perf:
	python3 tool/perf.py "$(DEVICE)" $(PASSES)

# Logs in build/stability/.
SCENARIOS ?=
stability:
	python3 tool/stability.py "$(DEVICE)" $(SCENARIOS)

package:
	python3 tool/package.py

models:
	python3 tool/models.py

site: site-shots
	cd website && npm install && npm run dev

site-build: site-shots site-check
	cd website && npm ci && npm run build

site-shots:
	python3 tool/render_shots.py
	python3 tool/render_charts.py

site-check:
	cd tool && dart run check_site_snippets.dart
