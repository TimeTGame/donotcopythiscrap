import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';

typedef AvatarIdentity = ({String server, String username});

final userAvatarProvider = FutureProvider.family<Uint8List?, AvatarIdentity>((
  ref,
  identity,
) async {
  return ref.watch(avatarRepositoryProvider).load();
});

final avatarControllerProvider = Provider<AvatarController>(
  AvatarController.new,
);

class AvatarController {
  AvatarController(this.ref);

  final Ref ref;

  Future<bool> pickAndUploadFromGallery() async {
    final changed =
        await ref.read(avatarRepositoryProvider).pickAndUploadFromGallery();
    if (changed) _invalidateCurrent();
    return changed;
  }

  Future<void> delete() async {
    await ref.read(avatarRepositoryProvider).delete();
    _invalidateCurrent();
  }

  void _invalidateCurrent() {
    final username =
        ref.read(sessionControllerProvider).value?.bootstrap?.user.username ??
        '';
    final identity = (
      server: ref.read(apiClientProvider).baseUrl,
      username: username.trim().toLowerCase(),
    );
    ref.invalidate(userAvatarProvider(identity));
  }
}
