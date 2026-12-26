import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/ai_consent_dialog.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/llm.dart';
import 'labels.dart';

const _saveButton = Key('llm.save');
const _testButton = Key('llm.test');
const _labelField = Key('llm.label');
const _keyField = Key('llm.key');
const _modelField = Key('llm.model');
const _baseUrlField = Key('llm.baseUrl');
const _typeField = Key('llm.type');
const _tokenCapField = Key('llm.tokenCap');
const _costCapField = Key('llm.costCap');

/// Adds or edits one provider. The API key goes to secure storage only after
/// the provider row exists, so it never appears in the database.
class LlmProviderFormScreen extends ConsumerStatefulWidget {
  const LlmProviderFormScreen({super.key, this.provider});

  final LlmProvider? provider;

  @override
  ConsumerState<LlmProviderFormScreen> createState() =>
      _LlmProviderFormScreenState();
}

class _LlmProviderFormScreenState extends ConsumerState<LlmProviderFormScreen> {
  late final TextEditingController _label;
  late final TextEditingController _key;
  late final TextEditingController _model;
  late final TextEditingController _baseUrl;
  late final TextEditingController _tokenCap;
  late final TextEditingController _costCap;
  late final TextEditingController _priority;
  late LlmProviderType _type;
  late bool _enabled;
  late bool _consented;
  String? _consentedEndpoint;
  bool _hasKey = false;
  bool _saving = false;
  bool _testing = false;
  String? _testResult;
  bool _testOk = false;

  LlmProvider? get _editing => widget.provider;

  @override
  void initState() {
    super.initState();
    final provider = _editing;
    _type = provider?.type ?? LlmProviderType.deepseek;
    _label = TextEditingController(text: provider?.label ?? _type.label);
    _key = TextEditingController();
    _model = TextEditingController(
      text: provider?.defaultModel ?? _type.defaultModel,
    );
    _baseUrl = TextEditingController(text: provider?.baseUrl ?? '');
    _tokenCap = TextEditingController(
      text: provider?.dailyTokenCap?.toString() ?? '',
    );
    _costCap = TextEditingController(
      text: provider?.dailyCostCap?.toString() ?? '',
    );
    _priority = TextEditingController(text: '${provider?.priority ?? 0}');
    _enabled = provider?.enabled ?? true;
    _consented = provider?.aiConsented ?? false;
    _consentedEndpoint = provider != null && _consented
        ? _endpointKey(provider)
        : null;
    _loadKeyState();
  }

  Future<void> _loadKeyState() async {
    final id = _editing?.id;
    if (id == null) return;
    final key = await ref.read(llmKeyStoreProvider).read(id);
    if (!mounted) return;
    setState(() => _hasKey = key != null && key.trim().isNotEmpty);
  }

  @override
  void dispose() {
    _label.dispose();
    _key.dispose();
    _model.dispose();
    _baseUrl.dispose();
    _tokenCap.dispose();
    _costCap.dispose();
    _priority.dispose();
    super.dispose();
  }

  /// A custom provider's price is unknown, so a dollar cap would never trigger.
  bool get _hasCostCap => _type != LlmProviderType.custom;

  bool get _insecureBaseUrl =>
      _type == LlmProviderType.custom && !isSafeEndpoint(_baseUrl.text);

  LlmProvider _formProvider() => LlmProvider(
    id: _editing?.id,
    type: _type,
    label: _label.text.trim(),
    baseUrl: _type == LlmProviderType.custom ? _baseUrl.text.trim() : null,
    defaultModel: _model.text.trim(),
    priority: int.tryParse(_priority.text.trim()) ?? 0,
    enabled: _enabled,
    dailyTokenCap: _positiveInt(_tokenCap.text),
    dailyCostCap: _hasCostCap ? _positiveDouble(_costCap.text) : null,
    aiConsented: _consented,
  );

  bool _consentCoversDraft() {
    if (!_consented) return false;
    if (_consentedEndpoint == _endpointKey(_formProvider())) return true;
    _consented = false;
    _consentedEndpoint = null;
    return false;
  }

  void _resetConsent() {
    _consented = false;
    _consentedEndpoint = null;
  }

  Future<String?> _enteredOrStoredKey() async {
    final typed = _key.text.trim();
    if (typed.isNotEmpty) return typed;
    final id = _editing?.id;
    if (id == null) return null;
    final stored = await ref.read(llmKeyStoreProvider).read(id);
    return stored != null && stored.trim().isNotEmpty ? stored : null;
  }

  Future<void> _test() async {
    final l10n = AppLocalizations.of(context);
    final key = await _enteredOrStoredKey();
    if (key == null) {
      _show(l10n.noApiKey);
      return;
    }
    if (!mounted) return;
    if (_insecureBaseUrl) {
      _show(l10n.insecureBaseUrl);
      return;
    }
    if (!_consentCoversDraft()) {
      final provider = _label.text.trim().isEmpty
          ? _type.label
          : _label.text.trim();
      if (!await confirmAiConsent(context, provider: provider)) return;
      if (!mounted) return;
      _consented = true;
      _consentedEndpoint = _endpointKey(_formProvider());
    }
    setState(() {
      _testing = true;
      _testResult = null;
    });
    try {
      final response = await ref
          .read(llmConnectionTesterProvider)
          .test(_formProvider(), key);
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testOk = true;
        _testResult = l10n.connectionOk(response.text);
      });
    } on LlmFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testOk = false;
        _testResult = l10n.connectionFailed(failure.message);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testOk = false;
        _testResult = l10n.connectionFailed(l10n.retry);
      });
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_label.text.trim().isEmpty ||
        (_type == LlmProviderType.custom && _baseUrl.text.trim().isEmpty) ||
        _model.text.trim().isEmpty ||
        ((_tokenCap.text.trim().isNotEmpty) &&
            _positiveInt(_tokenCap.text) == null) ||
        (_hasCostCap &&
            _costCap.text.trim().isNotEmpty &&
            _positiveDouble(_costCap.text) == null)) {
      _show(l10n.invalidProvider);
      return;
    }
    if (_insecureBaseUrl) {
      _show(l10n.insecureBaseUrl);
      return;
    }
    if (!_consentCoversDraft() && (_key.text.trim().isNotEmpty || _hasKey)) {
      final provider = _label.text.trim().isEmpty
          ? _type.label
          : _label.text.trim();
      if (await confirmAiConsent(context, provider: provider)) {
        _consented = true;
        _consentedEndpoint = _endpointKey(_formProvider());
      }
      if (!mounted) return;
    }
    setState(() => _saving = true);
    try {
      final draft = _formProvider();
      final saved = await ref.read(llmRepositoryProvider).saveProvider(draft);
      final id = saved.id;
      final typedKey = _key.text.trim();
      if (id != null && typedKey.isNotEmpty) {
        try {
          await ref.read(llmKeyStoreProvider).write(id, typedKey);
        } catch (_) {
          // A new provider without its key is unusable; do not leave it behind.
          if (draft.id == null) {
            await ref.read(llmRepositoryProvider).deleteProvider(id);
          }
          rethrow;
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.providerSaveError);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing == null ? l10n.addProvider : l10n.editProvider),
        actions: [
          TextButton(
            key: _saveButton,
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<LlmProviderType>(
              isExpanded: true,
              key: _typeField,
              initialValue: _type,
              decoration: InputDecoration(labelText: l10n.providerType),
              items: [
                for (final type in LlmProviderType.values)
                  DropdownMenuItem(
                    value: type,
                    child: Text(providerTypeLabel(type, l10n)),
                  ),
              ],
              onChanged: (type) {
                if (type == null) return;
                setState(() {
                  if (type != _type) _resetConsent();
                  _type = type;
                  if (_editing == null) {
                    _label.text = type.label;
                    _model.text = type.defaultModel;
                    _baseUrl.clear();
                  }
                });
              },
            ),
            const SizedBox(height: 16),
            TextField(
              key: _labelField,
              controller: _label,
              decoration: InputDecoration(labelText: l10n.providerLabel),
            ),
            if (_type == LlmProviderType.custom) ...[
              const SizedBox(height: 16),
              TextField(
                key: _baseUrlField,
                controller: _baseUrl,
                keyboardType: TextInputType.url,
                onChanged: (_) => _resetConsent(),
                decoration: InputDecoration(
                  labelText: l10n.providerBaseUrl,
                  hintText: 'https://openrouter.ai/api/v1',
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              key: _modelField,
              controller: _model,
              decoration: InputDecoration(labelText: l10n.providerModel),
            ),
            const SizedBox(height: 16),
            TextField(
              key: _keyField,
              controller: _key,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.providerApiKey,
                helperText: _hasKey
                    ? l10n.providerApiKeySet
                    : l10n.providerApiKeyHint,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: _tokenCapField,
                    controller: _tokenCap,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.providerDailyTokenCap,
                    ),
                  ),
                ),
                if (_hasCostCap) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: _costCapField,
                      controller: _costCap,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.providerDailyCostCap,
                        helperText: l10n.providerCostCapHint,
                        helperMaxLines: 3,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _priority,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.providerPriority),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.providerEnabled),
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: _testButton,
              onPressed: _testing ? null : _test,
              icon: _testing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.wifi_tethering),
              label: Text(l10n.testConnection),
            ),
            if (_testResult case final result?) ...[
              const SizedBox(height: 16),
              Builder(
                builder: (context) {
                  final theme = Theme.of(context);
                  final scheme = theme.colorScheme;
                  final accent = _testOk ? scheme.primary : scheme.error;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        accent.withValues(alpha: 0.1),
                        scheme.surface,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _testOk
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          size: 20,
                          color: accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            result,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

int? _positiveInt(String text) {
  final value = int.tryParse(text.trim());
  return value == null || value <= 0 ? null : value;
}

double? _positiveDouble(String text) {
  final value = double.tryParse(text.trim());
  return value == null || value <= 0 ? null : value;
}

String _endpointKey(LlmProvider provider) =>
    '${provider.type.name}:${provider.endpointBase}';
