import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/features/auth/presentation/auth_messages.dart';
import 'package:alpaso/features/connection/presentation/app_error_view.dart';
import 'package:alpaso/features/profile/data/support_providers.dart';
import 'package:alpaso/features/profile/domain/support_case.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Parte 9G. Mis consultas: lo que la cuenta escribió en Ayuda y nuestras
/// respuestas. Al responder, el servidor deja el aviso "Respondimos tu
/// consulta", que trae aquí.
class SupportCasesScreen extends ConsumerWidget {
  const SupportCasesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cases = ref.watch(mySupportCasesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.supportMyCases)),
      body: switch (cases) {
        AsyncData(value: final List<SupportCase> list) when list.isEmpty =>
          EmptyState(
            key: const Key('support-cases-empty'),
            icon: Icons.forum_outlined,
            title: l10n.supportCasesEmpty,
            body: l10n.supportMyCasesHelp,
          ),
        AsyncData(value: final List<SupportCase> list) => RefreshIndicator(
          onRefresh: () => ref.refresh(mySupportCasesProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              for (final (i, item) in list.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Entrance(
                    index: i,
                    child: _CaseCard(item: item),
                  ),
                ),
            ],
          ),
        ),
        AsyncError(:final error) => AppErrorView(
          error: error,
          title: l10n.supportCasesLoadError,
          message: authFailureMessage(l10n, error),
          onRetry: () => ref.invalidate(mySupportCasesProvider),
        ),
        _ => const SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SkeletonList(count: 2),
        ),
      },
    );
  }
}

class _CaseCard extends StatelessWidget {
  const _CaseCard({required this.item});

  final SupportCase item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = DateFormat('d MMM', 'es');
    final resolved = item.isResolved;

    return Card(
      key: Key('support-case-${item.id}'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(item.subject, style: theme.textTheme.titleMedium),
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(
                    resolved ? Icons.mark_chat_read_outlined : Icons.schedule,
                    size: 16,
                    color: resolved ? AppColors.success : AppColors.muted,
                  ),
                  label: Text(
                    resolved ? l10n.supportCaseResolved : l10n.supportCaseOpen,
                  ),
                ),
              ],
            ),
            Text(
              l10n.supportCaseSent(date.format(item.createdAt)),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(item.message),
            if (resolved) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                key: Key('support-answer-${item.id}'),
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  border: Border(
                    left: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 3,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.supportCaseAnswer,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(item.resolution),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
