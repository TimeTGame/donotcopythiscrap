import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/generated/build_profile.g.dart';
import 'package:sharix_mobile/src/app/sharix_app.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [
        buildProfileProvider.overrideWithValue(generatedBuildProfile),
      ],
      child: const ShariXApp(),
    ),
  );
}
