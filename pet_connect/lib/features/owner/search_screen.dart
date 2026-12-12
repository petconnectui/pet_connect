import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/provider_card.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

const minSearchLength = 2;

final providerSearchProvider = FutureProvider.autoDispose.family<List<ProviderProfile>, String>(
  (ref, text) => ref.watch(databaseServiceProvider).searchProviders(text),
);

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // Waits until the user stops typing, so each letter does not start a new request.
  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim());
    });
    setState(() {});
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: (value) => setState(() => _query = value.trim()),
          decoration: InputDecoration(
            hintText: 'Search providers by name',
            prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 20),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(PhosphorIconsRegular.x, size: 18),
                    onPressed: _clear,
                  ),
          ),
        ),
        actions: const [SizedBox(width: Space.md)],
      ),
      body: _query.length < minSearchLength ? const _Hint() : _results(),
    );
  }

  Widget _results() {
    final me = ref.watch(myLocationProvider).valueOrNull;
    return AsyncView(
      value: ref.watch(providerSearchProvider(_query)),
      onRetry: () => ref.invalidate(providerSearchProvider(_query)),
      builder: (list) => list.isEmpty
          ? EmptyState(
              icon: PhosphorIconsRegular.magnifyingGlassMinus,
              title: 'No providers found',
              message: 'No approved provider matches "$_query".',
              action: OutlinedButton(onPressed: _clear, child: const Text('Clear search')),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(Space.screen),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: Space.lg),
              itemBuilder: (context, i) => ProviderCard(
                provider: list[i],
                distanceMeters: distanceTo(me, list[i]),
                onView: () => context.push(Routes.providerProfile(list[i].id)),
              ),
            ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) => const EmptyState(
        icon: PhosphorIconsRegular.magnifyingGlass,
        title: 'Search pet care',
        message: 'Type at least $minSearchLength letters of a groomer, vet or sitter name.',
      );
}
