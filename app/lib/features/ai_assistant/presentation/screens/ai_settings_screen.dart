import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ai/byok_key_service.dart';
import '../../../../core/ai/ai_usage_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../providers/ai_provider.dart';

final _selectedOrgProvider = StateProvider<String?>((ref) => null);

final _keyInfoProvider = FutureProvider.family<ByokKeyInfo, String>((
  ref,
  orgId,
) async {
  final service = ref.watch(byokKeyServiceProvider);
  final result = await service.getKeyInfo(
    organizationId: orgId,
    provider: 'grok',
  );
  return result.when(
    success: (info) => info,
    failure: (_) => ByokKeyInfo.notConfigured(orgId),
  );
});

final _usageSummaryProvider = FutureProvider.family<AiUsageSummary, String>((
  ref,
  orgId,
) async {
  final service = ref.watch(aiUsageServiceProvider);
  final result = await service.getUsageSummary(organizationId: orgId);
  return result.when(
    success: (summary) => summary,
    failure: (_) => AiUsageSummary.empty('Last 30 days'),
  );
});

final _usageLimitsProvider = FutureProvider.family<AiUsageLimits, String>((
  ref,
  orgId,
) async {
  final service = ref.watch(aiUsageServiceProvider);
  final result = await service.getLimits(organizationId: orgId);
  return result.when(
    success: (limits) => limits,
    failure: (_) => const AiUsageLimits(),
  );
});

class AiSettingsScreen extends ConsumerStatefulWidget {
  const AiSettingsScreen({super.key});

  @override
  ConsumerState<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends ConsumerState<AiSettingsScreen> {
  final _keyController = TextEditingController();
  bool _isSaving = false;
  bool _isRevoking = false;
  bool _obscureKey = true;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final orgId = ref.watch(_selectedOrgProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('AI Configuration')),
      body: orgId == null
          ? _buildNoOrgState(theme)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProviderCard(theme, orgId),
                  const SizedBox(height: AppSpacing.md),
                  _buildApiKeySection(theme, orgId),
                  const SizedBox(height: AppSpacing.md),
                  _buildUsageSummaryCard(theme, orgId),
                  const SizedBox(height: AppSpacing.md),
                  _buildUsageLimitsSection(theme, orgId),
                ],
              ),
            ),
    );
  }

  Widget _buildNoOrgState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.business, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Select an organization to configure AI',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'AI API keys are managed at the organization level.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderCard(ThemeData theme, String orgId) {
    final keyInfoAsync = ref.watch(_keyInfoProvider(orgId));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.smart_toy, color: AppColors.primary),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Grok (xAI)', style: theme.textTheme.titleMedium),
                      Text(
                        'AI-powered IoT intelligence',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                keyInfoAsync.when(
                  data: (info) => _buildStatusChip(theme, info.status),
                  loading: () => const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (_, __) =>
                      _buildStatusChip(theme, AiProviderStatus.error),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(ThemeData theme, AiProviderStatus status) {
    final (color, icon) = switch (status) {
      AiProviderStatus.active => (AppColors.success, Icons.check_circle),
      AiProviderStatus.validating => (AppColors.warning, Icons.sync),
      AiProviderStatus.invalid => (AppColors.error, Icons.error),
      AiProviderStatus.rateLimited => (AppColors.warning, Icons.speed),
      AiProviderStatus.unavailable => (AppColors.offline, Icons.cloud_off),
      AiProviderStatus.error => (AppColors.error, Icons.error_outline),
      AiProviderStatus.notConfigured => (
        theme.colorScheme.outline,
        Icons.key_off,
      ),
    };

    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(
        status.displayName,
        style: theme.textTheme.labelSmall?.copyWith(color: color),
      ),
      side: BorderSide(color: color.withAlpha(80)),
      backgroundColor: color.withAlpha(15),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildApiKeySection(ThemeData theme, String orgId) {
    final keyInfoAsync = ref.watch(_keyInfoProvider(orgId));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('API Key', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            keyInfoAsync.when(
              data: (info) => info.isConfigured
                  ? _buildConfiguredKey(theme, orgId, info)
                  : _buildKeyInput(theme, orgId),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => _buildKeyInput(theme, orgId),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyInput(ThemeData theme, String orgId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Enter your xAI API key to enable Grok intelligence.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _keyController,
          obscureText: _obscureKey,
          decoration: InputDecoration(
            hintText: 'xai-...',
            prefixIcon: const Icon(Icons.key),
            suffixIcon: IconButton(
              icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _obscureKey = !_obscureKey),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isSaving ? null : () => _saveKey(orgId),
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save),
            label: Text(_isSaving ? 'Saving...' : 'Save & Validate'),
          ),
        ),
      ],
    );
  }

  Widget _buildConfiguredKey(ThemeData theme, String orgId, ByokKeyInfo info) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.lock, size: 16),
            const SizedBox(width: 8),
            Text(
              '●●●●●●●●...${info.maskedKey ?? '****'}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        if (info.lastValidatedAt != null) ...[
          const SizedBox(height: 4),
          Text(
            'Last validated: ${_formatDate(info.lastValidatedAt!)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSaving ? null : () => _replaceKey(orgId),
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Replace Key'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isRevoking ? null : () => _revokeKey(orgId),
                icon: _isRevoking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline, color: AppColors.error),
                label: Text(
                  _isRevoking ? 'Revoking...' : 'Revoke',
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUsageSummaryCard(ThemeData theme, String orgId) {
    final usageAsync = ref.watch(_usageSummaryProvider(orgId));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Usage Summary', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            usageAsync.when(
              data: (summary) => Column(
                children: [
                  _buildUsageRow(
                    theme,
                    'Total Requests',
                    '${summary.totalRequests}',
                  ),
                  _buildUsageRow(
                    theme,
                    'Successful',
                    '${summary.successfulRequests}',
                  ),
                  _buildUsageRow(theme, 'Failed', '${summary.failedRequests}'),
                  _buildUsageRow(
                    theme,
                    'Input Tokens',
                    _formatNumber(summary.totalInputTokens),
                  ),
                  _buildUsageRow(
                    theme,
                    'Output Tokens',
                    _formatNumber(summary.totalOutputTokens),
                  ),
                  _buildUsageRow(
                    theme,
                    'Avg Latency',
                    '${summary.averageLatencyMs}ms',
                  ),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Text(
                'Failed to load usage data',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsageRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildUsageLimitsSection(ThemeData theme, String orgId) {
    final limitsAsync = ref.watch(_usageLimitsProvider(orgId));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Usage Limits', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            limitsAsync.when(
              data: (limits) => Column(
                children: [
                  SwitchListTile(
                    title: const Text('AI Enabled'),
                    subtitle: const Text('Allow AI requests for this org'),
                    value: limits.enabled,
                    onChanged: (val) => _updateLimits(
                      orgId,
                      AiUsageLimits(
                        maxRequestsPerHour: limits.maxRequestsPerHour,
                        maxRequestsPerDay: limits.maxRequestsPerDay,
                        maxContextTokens: limits.maxContextTokens,
                        maxResponseTokens: limits.maxResponseTokens,
                        enabled: val,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                  _buildUsageRow(
                    theme,
                    'Max requests / hour',
                    '${limits.maxRequestsPerHour}',
                  ),
                  _buildUsageRow(
                    theme,
                    'Max requests / day',
                    '${limits.maxRequestsPerDay}',
                  ),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Text(
                'Failed to load limits',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveKey(String orgId) async {
    final key = _keyController.text.trim();
    if (key.isEmpty) {
      _showSnackBar('Please enter an API key');
      return;
    }

    setState(() => _isSaving = true);
    final service = ref.read(byokKeyServiceProvider);
    final result = await service.saveApiKey(
      organizationId: orgId,
      provider: 'grok',
      apiKey: key,
    );
    setState(() => _isSaving = false);

    result.when(
      success: (_) {
        _keyController.clear();
        ref.invalidate(_keyInfoProvider(orgId));
        ref.invalidate(_usageSummaryProvider(orgId));
        _showSnackBar('API key saved and validated');
      },
      failure: (f) => _showSnackBar('Error: ${f.message}'),
    );
  }

  void _replaceKey(String orgId) {
    ref.read(_keyInfoProvider(orgId));
    showDialog(
      context: context,
      builder: (ctx) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Replace API Key'),
          content: TextField(
            controller: controller,
            obscureText: true,
            decoration: const InputDecoration(
              hintText: 'xai-...',
              prefixIcon: Icon(Icons.key),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                _keyController.text = controller.text;
                await _saveKey(orgId);
              },
              child: const Text('Replace'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _revokeKey(String orgId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revoke API Key?'),
        content: const Text(
          'This will disable AI features for this organization. '
          'You can add a new key later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isRevoking = true);
    final service = ref.read(byokKeyServiceProvider);
    final result = await service.revokeApiKey(
      organizationId: orgId,
      provider: 'grok',
    );
    setState(() => _isRevoking = false);

    result.when(
      success: (_) {
        ref.invalidate(_keyInfoProvider(orgId));
        _showSnackBar('API key revoked');
      },
      failure: (f) => _showSnackBar('Error: ${f.message}'),
    );
  }

  Future<void> _updateLimits(String orgId, AiUsageLimits limits) async {
    final service = ref.read(aiUsageServiceProvider);
    final result = await service.updateLimits(
      organizationId: orgId,
      limits: limits,
    );
    result.when(
      success: (_) {
        ref.invalidate(_usageLimitsProvider(orgId));
        _showSnackBar('Limits updated');
      },
      failure: (f) => _showSnackBar('Error: ${f.message}'),
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}
