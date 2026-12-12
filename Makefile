FVM_FLUTTER := fvm flutter
FVM_DART := fvm dart
STAGING_ENV := env/staging.json
EXAMPLE_STAGING_ENV := env/staging.example.json

.PHONY: help get codegen codegen-watch format format-check analyze test check \
	run-android run-ios run-web build-web ensure-staging-env

help:
	@echo "PlanB developer commands:"
	@echo "  make get           Install Flutter/Dart dependencies"
	@echo "  make codegen       Run build_runner (freezed, json_serializable, riverpod)"
	@echo "  make codegen-watch Run build_runner in watch mode"
	@echo "  make format        Format lib/ and test/"
	@echo "  make format-check  Verify formatting without modifying files"
	@echo "  make analyze       Run flutter analyze"
	@echo "  make test          Run flutter test"
	@echo "  make check         Run format-check, analyze, and test"
	@echo "  make run-android   Run on Android with env/staging.json"
	@echo "  make run-ios       Run on iOS with env/staging.json"
	@echo "  make run-web       Run on Chrome (Wasm) with env/staging.json"
	@echo "  make build-web     Build web release (Wasm) with env/staging.json"

ensure-staging-env:
	@if [ ! -f "$(STAGING_ENV)" ]; then \
		echo "Missing $(STAGING_ENV). Copy $(EXAMPLE_STAGING_ENV) to $(STAGING_ENV) and fill in your keys."; \
		exit 1; \
	fi

get:
	$(FVM_FLUTTER) pub get

codegen:
	$(FVM_DART) run build_runner build

codegen-watch:
	$(FVM_DART) run build_runner watch

format:
	$(FVM_DART) format lib test

format-check:
	$(FVM_DART) format --output=none --set-exit-if-changed lib test

analyze:
	$(FVM_FLUTTER) analyze

test:
	$(FVM_FLUTTER) test

check: format-check analyze test

run-android: ensure-staging-env
	$(FVM_FLUTTER) run -d android --dart-define-from-file=$(STAGING_ENV)

run-ios: ensure-staging-env
	$(FVM_FLUTTER) run -d ios --dart-define-from-file=$(STAGING_ENV)

run-web: ensure-staging-env
	$(FVM_FLUTTER) run -d chrome --wasm --dart-define-from-file=$(STAGING_ENV)

build-web: ensure-staging-env
	$(FVM_FLUTTER) build web --wasm --dart-define-from-file=$(STAGING_ENV)
