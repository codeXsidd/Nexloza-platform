import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/api_gateway_entity.dart';
import '../providers/api_gateway_provider.dart';

class ApiGatewayScreen extends ConsumerStatefulWidget {
  const ApiGatewayScreen({super.key});

  @override
  ConsumerState<ApiGatewayScreen> createState() => _ApiGatewayScreenState();
}

class _ApiGatewayScreenState extends ConsumerState<ApiGatewayScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(apiGatewayProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(apiGatewayProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('API Gateway'),
        actions: [
          DropdownButton<String?>(
            value: state.selectedVersion,
            hint: const Text('All versions'),
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: null, child: Text('All')),
              DropdownMenuItem(value: 'v1', child: Text('v1')),
              DropdownMenuItem(value: 'v2', child: Text('v2')),
            ],
            onChanged: (v) =>
                ref.read(apiGatewayProvider.notifier).selectVersion(v),
          ),
          AppSpacing.horizontalSm,
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.endpoints.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.api,
                          size: 64, color: theme.colorScheme.outline),
                      AppSpacing.verticalMd,
                      Text('No API endpoints',
                          style: theme.textTheme.titleMedium),
                      AppSpacing.verticalSm,
                      Text(
                        'API endpoints will appear here once configured',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    _RateLimitCard(),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        itemCount: state.endpoints.length,
                        itemBuilder: (context, index) {
                          return _EndpointTile(
                              endpoint: state.endpoints[index]);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _RateLimitCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, 0),
      child: Card(
        color: theme.colorScheme.primaryContainer,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Row(
            children: [
              Icon(Icons.speed,
                  color: theme.colorScheme.onPrimaryContainer),
              AppSpacing.horizontalMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rate Limiting',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      'Requests are throttled per API key tier',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer
                            .withAlpha(180),
                      ),
                    ),
                  ],
                ),
              ),
              _TierChip(tier: RateLimitTier.free),
            ],
          ),
        ),
      ),
    );
  }
}

class _TierChip extends StatelessWidget {
  final RateLimitTier tier;
  const _TierChip({required this.tier});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(25),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '${tier.displayName} · ${tier.requestsPerMinute}/min',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _EndpointTile extends StatelessWidget {
  final ApiEndpoint endpoint;
  const _EndpointTile({required this.endpoint});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final methodColor = switch (endpoint.method) {
      ApiEndpointMethod.get => AppColors.success,
      ApiEndpointMethod.post => AppColors.info,
      ApiEndpointMethod.put => AppColors.warning,
      ApiEndpointMethod.patch => AppColors.warning,
      ApiEndpointMethod.delete => AppColors.error,
    };

    final statusColor = switch (endpoint.status) {
      ApiEndpointStatus.active => AppColors.success,
      ApiEndpointStatus.deprecated => AppColors.warning,
      ApiEndpointStatus.disabled => AppColors.offline,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: Container(
          width: 56,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: methodColor.withAlpha(25),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            endpoint.method.displayName,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: methodColor,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
        title: Text(
          endpoint.path,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: endpoint.description != null
            ? Text(
                endpoint.description!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                endpoint.status.displayName,
                style: TextStyle(color: statusColor, fontSize: 10),
              ),
            ),
            if (endpoint.requiresAuth) ...[
              const SizedBox(width: 4),
              Icon(Icons.lock_outline,
                  size: 14, color: theme.colorScheme.outline),
            ],
          ],
        ),
      ),
    );
  }
}
