import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/billing_entity.dart';

final billingProvider = StateProvider<BillingInfo>(
  (ref) => const BillingInfo(),
);

class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billing = ref.watch(billingProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Billing & Plans')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _CurrentPlanCard(billing: billing),
          AppSpacing.verticalMd,
          Text('Available Plans', style: theme.textTheme.titleMedium),
          AppSpacing.verticalSm,
          ...BillingPlan.values.map(
            (plan) => _PlanCard(plan: plan, isCurrent: billing.plan == plan),
          ),
        ],
      ),
    );
  }
}

class _CurrentPlanCard extends StatelessWidget {
  final BillingInfo billing;
  const _CurrentPlanCard({required this.billing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = switch (billing.status) {
      BillingStatus.active || BillingStatus.trialing => AppColors.success,
      BillingStatus.pastDue => AppColors.warning,
      BillingStatus.canceled => AppColors.error,
    };

    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.credit_card, color: theme.colorScheme.primary),
                AppSpacing.horizontalSm,
                Text('Current Plan', style: theme.textTheme.titleMedium),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    billing.status.displayName,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.verticalMd,
            Text(
              billing.plan.displayName,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            AppSpacing.verticalXs,
            Text(
              billing.plan.monthlyPrice == 0
                  ? 'Free forever'
                  : '\$${billing.plan.monthlyPrice}/month',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (billing.daysRemaining > 0) ...[
              AppSpacing.verticalSm,
              Text(
                '${billing.daysRemaining} days remaining in period',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final BillingPlan plan;
  final bool isCurrent;
  const _PlanCard({required this.plan, required this.isCurrent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: isCurrent
          ? RoundedRectangleBorder(
              side: BorderSide(color: theme.colorScheme.primary, width: 2),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  plan.displayName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  plan.monthlyPrice == 0 ? 'Free' : '\$${plan.monthlyPrice}/mo',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            AppSpacing.verticalSm,
            _FeatureRow(
              label: 'Devices',
              value: plan.deviceLimit == -1
                  ? 'Unlimited'
                  : '${plan.deviceLimit}',
            ),
            _FeatureRow(
              label: 'API Calls/Day',
              value: plan.apiCallsPerDay == -1
                  ? 'Unlimited'
                  : '${plan.apiCallsPerDay}',
            ),
            AppSpacing.verticalSm,
            if (isCurrent)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: null,
                  child: const Text('Current Plan'),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Plan change to ${plan.name} requires billing configuration',
                        ),
                      ),
                    );
                  },
                  child: Text(plan.monthlyPrice == 0 ? 'Downgrade' : 'Upgrade'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String label;
  final String value;
  const _FeatureRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, size: 16, color: AppColors.success),
          const SizedBox(width: 8),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
