import 'package:flutter/material.dart';

import '../../../../core/ai/rule_suggestion_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../../rule_engine/domain/entities/rule_node_type.dart';

class RulePreviewWidget extends StatelessWidget {
  final RuleSuggestion suggestion;
  final List<String> validationErrors;

  const RulePreviewWidget({
    super.key,
    required this.suggestion,
    this.validationErrors = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grouped = _groupByCategory(suggestion.nodes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Rule Graph', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        for (final entry in grouped.entries) ...[
          _CategoryHeader(category: entry.key),
          const SizedBox(height: 4),
          ...entry.value.map(
            (node) => _NodeTile(node: node, hasError: _nodeHasError(node.id)),
          ),
          if (entry.key != grouped.keys.last) ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Icon(
                  Icons.arrow_downward,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
        if (suggestion.edges.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${suggestion.edges.length} connection${suggestion.edges.length == 1 ? '' : 's'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  bool _nodeHasError(String nodeId) {
    return validationErrors.any((e) => e.contains(nodeId));
  }

  Map<RuleNodeCategory, List<SuggestedNode>> _groupByCategory(
    List<SuggestedNode> nodes,
  ) {
    final grouped = <RuleNodeCategory, List<SuggestedNode>>{};
    for (final node in nodes) {
      final nodeType = _resolveNodeType(node.type);
      if (nodeType == null) continue;
      grouped.putIfAbsent(nodeType.category, () => []).add(node);
    }
    final ordered = <RuleNodeCategory, List<SuggestedNode>>{};
    for (final cat in [
      RuleNodeCategory.trigger,
      RuleNodeCategory.condition,
      RuleNodeCategory.flow,
      RuleNodeCategory.action,
    ]) {
      if (grouped.containsKey(cat)) {
        ordered[cat] = grouped[cat]!;
      }
    }
    return ordered;
  }

  static RuleNodeType? _resolveNodeType(String typeName) {
    for (final t in RuleNodeType.values) {
      if (t.name == typeName || t.dbValue == typeName) return t;
    }
    return null;
  }
}

class _CategoryHeader extends StatelessWidget {
  final RuleNodeCategory category;

  const _CategoryHeader({required this.category});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(category.icon, size: 16, color: category.color),
        const SizedBox(width: 6),
        Text(
          category.displayName,
          style: theme.textTheme.labelMedium?.copyWith(
            color: category.color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _NodeTile extends StatelessWidget {
  final SuggestedNode node;
  final bool hasError;

  const _NodeTile({required this.node, this.hasError = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nodeType = RulePreviewWidget._resolveNodeType(node.type);

    return Card(
      margin: const EdgeInsets.only(left: 22, bottom: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 8,
        ),
        child: Row(
          children: [
            if (nodeType != null)
              Icon(nodeType.icon, size: 18, color: nodeType.category.color)
            else
              const Icon(Icons.help_outline, size: 18, color: AppColors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    node.label.isNotEmpty
                        ? node.label
                        : (nodeType?.displayName ?? node.type),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (node.config.isNotEmpty)
                    Text(
                      _configSummary(node.config),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (hasError)
              const Icon(Icons.error, size: 16, color: AppColors.error),
          ],
        ),
      ),
    );
  }

  String _configSummary(Map<String, dynamic> config) {
    final parts = <String>[];
    for (final entry in config.entries) {
      if (entry.value is Map || entry.value is List) continue;
      parts.add('${entry.key}: ${entry.value}');
      if (parts.length >= 3) break;
    }
    return parts.join(', ');
  }
}
