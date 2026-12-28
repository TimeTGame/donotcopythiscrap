#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

printf '\n== Stage 12.8 Flutter: localization/codegen ==\n'
flutter gen-l10n

printf '\n== Stage 12.8 Flutter: formatting ==\n'
dart format --output=none --set-exit-if-changed \
  lib/src/app/app_shell.dart \
  lib/src/app/menu_policy.dart \
  lib/src/core/models/mobile_models.dart \
  lib/src/core/presentation/terminology.dart \
  lib/src/dashboard/presentation/dashboard_screen.dart \
  lib/src/maps/presentation/map_objects_screen.dart \
  lib/src/orders/presentation/create_order_screen.dart \
  lib/src/orders/presentation/order_detail_screen.dart \
  lib/src/orders/presentation/order_provider_selector.dart \
  lib/src/resources/presentation/resources_screen.dart \
  test/menu_policy_test.dart

printf '\n== Stage 12.8 Flutter: analyzer ==\n'
flutter analyze

printf '\n== Stage 12.8 Flutter: tests ==\n'
flutter test

printf '\nStage 12.8 Flutter acceptance: OK\n'
