import '../../../core/l10n/app_localizations.dart';
import '../domain/llm.dart';

String taskLabel(LlmTask task, AppLocalizations l10n) => switch (task) {
  LlmTask.decoys => l10n.taskDecoys,
  LlmTask.verify => l10n.taskVerify,
  LlmTask.enrich => l10n.taskEnrich,
  LlmTask.suggest => l10n.taskSuggest,
};

String providerTypeLabel(LlmProviderType type, AppLocalizations l10n) =>
    type == LlmProviderType.custom ? l10n.providerTypeCustom : type.label;
