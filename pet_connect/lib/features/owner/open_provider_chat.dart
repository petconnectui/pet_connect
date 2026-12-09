import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../services/providers.dart';

/// Opens (or creates) the owner's chat with a provider.
/// [closeSheet] first closes the bottom sheet it was opened from.
Future<void> openProviderChat(
  BuildContext context,
  WidgetRef ref, {
  required String providerId,
  required String providerName,
  bool closeSheet = false,
}) async {
  final user = ref.read(appUserProvider).valueOrNull;
  if (user == null) return;
  final nav = Navigator.of(context);
  final router = GoRouter.of(context);
  await runWithSnack(ref, context, () async {
    final chat = await ref.read(databaseServiceProvider).openChat(
          ownerId: user.id,
          ownerName: user.name,
          providerId: providerId,
          providerName: providerName,
        );
    if (!context.mounted) return;
    if (closeSheet) nav.pop();
    router.push(Routes.chat(chat.id));
  });
}
