import 'package:flutter/material.dart';

import '../../update_manager.dart';

class UpdatePromptPanel extends StatelessWidget {
  const UpdatePromptPanel({
    super.key,
    required this.updateInfo,
    required this.onUpdate,
    required this.onLater,
    required this.onRetry,
    required this.isOpeningStore,
  });

  final AppUpdateInfo updateInfo;
  final VoidCallback onUpdate;
  final VoidCallback onLater;
  final VoidCallback onRetry;
  final bool isOpeningStore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isRequired = updateInfo.isRequired;
    final title = updateInfo.title.isNotEmpty
        ? updateInfo.title
        : isRequired
            ? 'Update required'
            : 'Update available';
    final message = updateInfo.message.isNotEmpty
        ? updateInfo.message
        : isRequired
            ? 'This version is no longer supported. Install $_targetDisplayVersion to continue using StudyVerse.'
            : 'A newer StudyVerse version is ready with improvements and fixes.';

    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: 0.58),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: colors.onSurface.withValues(alpha: 0.08),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 32,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF8F00).withValues(
                              alpha: 0.14,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            isRequired
                                ? Icons.security_update_warning_rounded
                                : Icons.system_update_alt_rounded,
                            color: const Color(0xFFFF8F00),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Installed ${updateInfo.currentVersion}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurface.withValues(
                                    alpha: 0.62,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.78),
                        height: 1.35,
                      ),
                    ),
                    if (updateInfo.releaseNotes.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.onSurface.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          updateInfo.releaseNotes,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.76),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        if (!isRequired) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isOpeningStore ? null : onLater,
                              child: const Text('Later'),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ] else ...[
                          Expanded(
                            child: TextButton.icon(
                              onPressed: isOpeningStore ? null : onRetry,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Retry'),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: isOpeningStore ? null : onUpdate,
                            icon: isOpeningStore
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.open_in_new_rounded),
                            label: Text(
                              isOpeningStore ? 'Opening' : 'Update now',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get _targetDisplayVersion {
    if (updateInfo.latestVersion.isNotEmpty) {
      return updateInfo.latestVersion;
    }

    return updateInfo.targetVersionLabel;
  }
}
