import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/ai_consent_dialog.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/llm.dart';
import 'labels.dart';
import 'llm_provider_form_screen.dart';
import 'llm_routes_screen.dart';
import 'providers.dart';

const _addButton = Key('llm.add');
const _routesButton = Key('llm.routes');

enum _ProviderAction { test, consent, revoke, edit, delete }

class LlmProvidersScreen extends ConsumerWidget {
  const LlmProvidersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final providers = ref.watch(llmProvidersProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.llmProviders),
        actions: [
          IconButton(
            key: _routesButton,
            tooltip: l10n.taskRouting,
            icon: const Icon(Icons.alt_route),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LlmRoutesScreen()),
            ),
          ),
          IconButton(
            key: _addButton,
            tooltip: l10n.addProvider,
            icon: const Icon(Icons.add),
            onPressed: () => _openForm(context, ref),
          ),
        ],
      ),
      body: PageBody(
        child: providers.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(llmProvidersProvider),
              child: Text(l10n.retry),
            ),
          ),
          data: (providers) => providers.isEmpty
              ? EmptyState(
                  icon: Icons.key_outlined,
                  message: l10n.llmProvidersEmpty,
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    for (final provider in providers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ProviderCard(
                          provider: provider,
                          onAction: (action) => switch (action) {
                            _ProviderAction.test => _test(
                              context,
                              ref,
                              provider,
                            ),
                            _ProviderAction.consent => _grantConsent(
                              context,
                              ref,
                              provider,
                            ),
                            _ProviderAction.revoke => _revokeConsent(
                              context,
                              ref,
                              provider,
                            ),
                            _ProviderAction.edit => _openForm(
                              context,
                              ref,
                              provider,
                            ),
                            _ProviderAction.delete => _delete(
                              context,
                              ref,
                              provider,
                            ),
                          },
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, [
    LlmProvider? provider,
  ]) async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => LlmProviderFormScreen(provider: provider),
      ),
    );
    if (saved ?? false) {
      // New settings may fix what failed, so nothing waits out its backoff.
      await ref.read(decoyRepositoryProvider)?.clearRetryWaits();
    }
    ref.invalidate(llmProvidersProvider);
    ref.invalidate(providerUsageProvider);
    _upgradeFallbackDecoys(ref);
  }

  void _upgradeFallbackDecoys(WidgetRef ref) {
    final upgrade = ref.read(upgradeDecoyPoolsProvider);
    if (upgrade != null) unawaited(upgrade.run(DateTime.now()));
  }

  Future<void> _test(
    BuildContext context,
    WidgetRef ref,
    LlmProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = provider.id;
    final key = id == null
        ? null
        : await ref.read(llmKeyStoreProvider).read(id);
    if (key == null || key.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.noApiKey)));
      return;
    }
    if (!context.mounted) return;
    if (!provider.aiConsented && id != null) {
      if (!await confirmAiConsent(context, provider: provider.label)) return;
      if (!context.mounted) return;
      await ref.read(llmRepositoryProvider).setConsent(id, true);
      ref.invalidate(llmProvidersProvider);
    }
    try {
      final response = await ref
          .read(llmConnectionTesterProvider)
          .test(provider, key);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.connectionOk(response.text))),
      );
    } on LlmFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.connectionFailed(failure.message))),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.connectionFailed(l10n.retry))),
      );
    }
  }

  Future<void> _grantConsent(
    BuildContext context,
    WidgetRef ref,
    LlmProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = provider.id;
    if (id == null) return;
    if (!await confirmAiConsent(context, provider: provider.label)) return;
    if (!context.mounted) return;
    await ref.read(llmRepositoryProvider).setConsent(id, true);
    ref.invalidate(llmProvidersProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.aiConsentGranted)));
    _upgradeFallbackDecoys(ref);
  }

  Future<void> _revokeConsent(
    BuildContext context,
    WidgetRef ref,
    LlmProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = provider.id;
    if (id == null) return;
    await ref.read(llmRepositoryProvider).setConsent(id, false);
    if (!context.mounted) return;
    ref.invalidate(llmProvidersProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.aiConsentRevoked)));
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    LlmProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteProvider),
        content: Text(l10n.deleteProviderConfirm(provider.label)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteProvider),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final id = provider.id;
    if (id != null) {
      await ref.read(llmRepositoryProvider).deleteProvider(id);
      await ref.read(llmKeyStoreProvider).delete(id);
    }
    ref.invalidate(llmProvidersProvider);
    ref.invalidate(providerUsageProvider);
    ref.invalidate(llmRoutesProvider);
  }
}

class _ProviderCard extends ConsumerWidget {
  const _ProviderCard({required this.provider, required this.onAction});

  final LlmProvider provider;
  final void Function(_ProviderAction action) onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final id = provider.id;
    final usage = id == null
        ? AsyncValue<List<LlmTaskUsage>>.data(const <LlmTaskUsage>[])
        : ref.watch(providerUsageProvider(id));

    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(provider.label, style: theme.textTheme.titleMedium),
              subtitle: Text(
                '${providerTypeLabel(provider.type, l10n)} · ${provider.model}'
                '${provider.enabled ? '' : ' · ${l10n.providerDisabled}'}'
                '${provider.aiConsented ? '' : ' · ${l10n.aiConsentOff}'}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              trailing: PopupMenuButton<_ProviderAction>(
                onSelected: onAction,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _ProviderAction.test,
                    child: Text(l10n.testConnection),
                  ),
                  PopupMenuItem(
                    value: provider.aiConsented
                        ? _ProviderAction.revoke
                        : _ProviderAction.consent,
                    child: Text(
                      provider.aiConsented
                          ? l10n.revokeAiConsent
                          : l10n.grantAiConsent,
                    ),
                  ),
                  PopupMenuItem(
                    value: _ProviderAction.edit,
                    child: Text(l10n.editProvider),
                  ),
                  PopupMenuItem(
                    value: _ProviderAction.delete,
                    child: Text(l10n.deleteProvider),
                  ),
                ],
              ),
            ),
            usage.when(
              loading: () => const SizedBox.shrink(),
              error: (error, stackTrace) => const SizedBox.shrink(),
              data: (usage) => _Usage(provider: provider, usage: usage),
            ),
          ],
        ),
      ),
    );
  }
}

class _Usage extends StatelessWidget {
  const _Usage({required this.provider, required this.usage});

  final LlmProvider provider;
  final List<LlmTaskUsage> usage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = usage.fold(
      LlmTokenUsage.zero,
      (sum, row) => sum + row.usage,
    );
    final cost = estimateCost(provider, tokens);
    final capped = provider.isOverCap(tokens);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          provider.type == LlmProviderType.custom
              ? l10n.usageTokensToday(_number(tokens.total))
              : l10n.usageToday(
                  _number(tokens.total),
                  cost < 0.01 && cost > 0
                      ? '<\$0.01'
                      : '\$${cost.toStringAsFixed(2)}',
                ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        for (final row in usage)
          if (row.usage.total > 0)
            Text(
              l10n.usageTask(
                taskLabel(row.task, l10n),
                row.usage.input,
                row.usage.cached,
                row.usage.output,
              ),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        if (capped)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.dailyCapReached,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }

  static String _number(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
