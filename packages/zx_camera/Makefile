# Shortcuts for the tasks in this package. From the root of the repository:
# `make camera-<target>`.

.DEFAULT_GOAL := help

.PHONY: help test core generate run perf

# The sanitizers of `make core`: none, address,undefined or thread.
SANITIZE ?=
DEVICE ?=
ARGS ?=

help:
	@echo "make test       Analyze and test the Dart code, with the real core"
	@echo "make core       Test the core in C, SANITIZE=address,undefined or thread"
	@echo "make generate   Generate the bindings to the core and the messages to the"
	@echo "                platforms after a change of src/*.h or tool/messages.dart"
	@echo "make run        Run the example, on DEVICE=<id>; ARGS=--release and others"
	@echo "make perf       zx_camera against the camera plugin on DEVICE=<id>: the"
	@echo "                example's diagnostics PASSES times (3), medians printed"
	@echo "                and held against tool/perf_budgets.py"

test:
	flutter analyze
	flutter test

core:
	cmake -S src/test -B build/core/$(or $(SANITIZE),plain) -DSANITIZE=$(SANITIZE)
	cmake --build build/core/$(or $(SANITIZE),plain)
	ctest --test-dir build/core/$(or $(SANITIZE),plain) --output-on-failure

generate:
	cd tool && dart pub get && dart run ffigen.dart && dart run pigeon --input messages.dart
	dart format lib

run:
	cd example && flutter run $(if $(DEVICE),-d "$(DEVICE)",) $(ARGS)

# Reports in build/perf/.
PASSES ?= 3
perf:
	python3 tool/perf.py "$(DEVICE)" $(PASSES)
