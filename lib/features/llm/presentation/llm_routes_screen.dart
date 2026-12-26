import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/llm.dart';
import 'labels.dart';
import 'providers.dart';

class LlmRoutesScreen extends ConsumerWidget {
  const LlmRoutesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final providers = ref.watch(llmProvidersProvider);
    final routes = ref.watch(llmRoutesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.taskRouting)),
      body: PageBody(
        child: providers.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(llmProvidersProvider),
              child: Text(l10n.retry),
            ),
          ),
          data: (providers) => routes.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(llmRoutesProvider),
                child: Text(l10n.retry),
              ),
            ),
            data: (routes) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Text(
                  l10n.taskRoutingHelp,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      for (
                        var index = 0;
                        index < LlmTask.values.length;
                        index++
                      ) ...[
                        if (index > 0) const Divider(height: 1),
                        Builder(
                          builder: (context) {
                            final task = LlmTask.values[index];
                            return _TaskTile(
                              task: task,
                              provider: providers
                                  .where(
                                    (provider) =>
                                        provider.id ==
                                        _routeFor(routes, task)?.providerId,
                                  )
                                  .firstOrNull,
                              route: _routeFor(routes, task),
                              onTap: () =>
                                  _edit(context, ref, providers, task, routes),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    List<LlmProvider> providers,
    LlmTask task,
    List<LlmRoute> routes,
  ) async {
    if (providers.isEmpty) return;
    final choice = await showDialog<_RouteChoice>(
      context: context,
      builder: (_) => _RouteDialog(
        task: task,
        providers: providers,
        route: _routeFor(routes, task),
      ),
    );
    if (choice == null) return;
    final repository = ref.read(llmRepositoryProvider);
    if (choice.providerId == null) {
      await repository.clearRoute(task);
    } else {
      await repository.saveRoute(
        LlmRoute(
          task: task,
          providerId: choice.providerId!,
          model: choice.model,
        ),
      );
    }
    ref.invalidate(llmRoutesProvider);
  }

  static LlmRoute? _routeFor(List<LlmRoute> routes, LlmTask task) =>
      routes.where((route) => route.task == task).firstOrNull;
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.provider,
    required this.route,
    required this.onTap,
  });

  final LlmTask task;
  final LlmProvider? provider;
  final LlmRoute? route;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final provider = this.provider;
    final detail = provider == null
        ? l10n.routeAutomatic
        : '${provider.label} · ${route?.model ?? provider.model}';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: Text(taskLabel(task, l10n), style: theme.textTheme.titleMedium),
      subtitle: Text(
        detail,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}

class _RouteChoice {
  const _RouteChoice(this.providerId, this.model);

  final int? providerId;
  final String? model;
}

const _autoProvider = -1;

class _RouteDialog extends StatefulWidget {
  const _RouteDialog({
    required this.task,
    required this.providers,
    required this.route,
  });

  final LlmTask task;
  final List<LlmProvider> providers;
  final LlmRoute? route;

  @override
  State<_RouteDialog> createState() => _RouteDialogState();
}

class _RouteDialogState extends State<_RouteDialog> {
  late int _providerId;
  late final TextEditingController _model;

  @override
  void initState() {
    super.initState();
    final routed = widget.route?.providerId;
    _providerId =
        routed != null &&
            widget.providers.any((provider) => provider.id == routed)
        ? routed
        : _autoProvider;
    _model = TextEditingController(text: widget.route?.model ?? '');
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(taskLabel(widget.task, l10n)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _providerId,
            decoration: InputDecoration(labelText: l10n.routeProvider),
            items: [
              DropdownMenuItem(
                value: _autoProvider,
                child: Text(l10n.routeAutomatic),
              ),
              for (final provider in widget.providers)
                if (provider.id case final id?)
                  DropdownMenuItem(value: id, child: Text(provider.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _providerId = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _model,
            decoration: InputDecoration(labelText: l10n.routeModel),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            _RouteChoice(
              _providerId == _autoProvider ? null : _providerId,
              _model.text.trim().isEmpty ? null : _model.text.trim(),
            ),
          ),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
