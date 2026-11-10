import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ai/rule_suggestion_service.dart';
import '../../../../routing/route_names.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../../rule_engine/data/rule_repository.dart';
import '../../data/ai_repository.dart';
import '../widgets/rule_preview_widget.dart';

enum _ScreenState { input, loading, preview, error }

class RuleAiScreen extends ConsumerStatefulWidget {
  final String? projectId;

  const RuleAiScreen({super.key, this.projectId});

  @override
  ConsumerState<RuleAiScreen> createState() => _RuleAiScreenState();
}

class _RuleAiScreenState extends ConsumerState<RuleAiScreen> {
  final _promptController = TextEditingController();
  _ScreenState _state = _ScreenState.input;
  RuleSuggestion? _suggestion;
  List<String> _validationErrors = [];
  String? _errorMessage;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _generateRule() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;

    setState(() {
      _state = _ScreenState.loading;
      _errorMessage = null;
      _suggestion = null;
      _validationErrors = [];
    });

    final service = ref.read(ruleSuggestionServiceProvider);
    final catalog = service.getNodeTypeCatalog();

    final repo = ref.read(aiRepositoryProvider);
    final result = await repo.sendMessage(
      message:
          'Generate a NexIoza automation rule for: "$prompt"\n\n'
          'Respond ONLY with a valid JSON object with this schema:\n'
          '{"description": "...", "nodes": [{"id": "n1", "type": "sensorBelowThreshold", "label": "...", "config": {...}}], '
          '"edges": [{"id": "e1", "source_node_id": "n1", "source_port": "out", "target_node_id": "n2", "target_port": "in"}], '
          '"explanation": "...", "warnings": []}\n\n'
          'Available node types:\n$catalog',
      projectId: widget.projectId,
      provider: 'grok',
    );

    result.when(
      success: (data) {
        try {
          final content = data['content'] as String? ?? '';
          final jsonStr = _extractJson(content);
          if (jsonStr == null) {
            setState(() {
              _state = _ScreenState.error;
              _errorMessage = 'AI did not return a valid rule structure.';
            });
            return;
          }

          final Map<String, dynamic> parsed;
          try {
            parsed = Map<String, dynamic>.from(jsonDecode(jsonStr) as Map);
          } catch (_) {
            setState(() {
              _state = _ScreenState.error;
              _errorMessage = 'Failed to parse AI response as JSON.';
            });
            return;
          }

          final suggestion = service.parseSuggestionFromAi(parsed);
          final errors = service.validateSuggestion(suggestion);

          setState(() {
            _suggestion = suggestion;
            _validationErrors = errors;
            _state = _ScreenState.preview;
          });
        } catch (e) {
          setState(() {
            _state = _ScreenState.error;
            _errorMessage = 'Failed to process AI response: $e';
          });
        }
      },
      failure: (f) {
        setState(() {
          _state = _ScreenState.error;
          _errorMessage = f.message;
        });
      },
    );
  }

  String? _extractJson(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end < 0 || end <= start) return null;
    return text.substring(start, end + 1);
  }

  Future<void> _saveAsDraft() async {
    if (_suggestion == null || widget.projectId == null) return;

    final service = ref.read(ruleSuggestionServiceProvider);
    final graph = service.suggestionToGraph(_suggestion!);
    final ruleRepo = ref.read(ruleRepositoryProvider);

    final createResult = await ruleRepo.createRule(
      projectId: widget.projectId!,
      name: _suggestion!.description.isNotEmpty
          ? _suggestion!.description
          : 'AI-Generated Rule',
      description: _suggestion!.explanation,
    );

    createResult.when(
      success: (rule) async {
        final saveResult = await ruleRepo.saveGraph(rule.id, graph);
        saveResult.when(
          success: (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Rule saved as draft')),
              );
              context.pushNamed(
                RouteNames.ruleDetail,
                pathParameters: {'id': rule.id},
              );
            }
          },
          failure: (f) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to save graph: ${f.message}')),
              );
            }
          },
        );
      },
      failure: (f) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to create rule: ${f.message}')),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('AI Rule Assistant')),
      body: switch (_state) {
        _ScreenState.input => _buildInput(theme),
        _ScreenState.loading => _buildLoading(theme),
        _ScreenState.preview => _buildPreview(theme),
        _ScreenState.error => _buildError(theme),
      },
    );
  }

  Widget _buildInput(ThemeData theme) {
    final service = ref.read(ruleSuggestionServiceProvider);
    final examples = service.getExamplePrompts();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Describe Your Automation', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Tell the AI what you want your automation to do, and it will '
            'generate a valid rule graph using existing node types.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _promptController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Describe your automation...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _generateRule,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Generate Rule'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Examples', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: examples.map((e) {
              return ActionChip(
                avatar: const Icon(Icons.lightbulb_outline, size: 16),
                label: Text(e, maxLines: 1, overflow: TextOverflow.ellipsis),
                onPressed: () {
                  _promptController.text = e;
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: AppSpacing.md),
          Text('Generating rule...', style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'AI is analyzing your request and creating a valid rule graph',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(ThemeData theme) {
    final suggestion = _suggestion!;
    final isValid = _validationErrors.isEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isValid
                            ? Icons.check_circle
                            : Icons.warning_amber_rounded,
                        color: isValid ? AppColors.success : AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          isValid
                              ? 'Valid Rule Generated'
                              : 'Rule Generated with Warnings',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  if (suggestion.description.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      suggestion.description,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          RulePreviewWidget(suggestion: suggestion),
          if (suggestion.explanation.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Explanation', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              suggestion.explanation,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (suggestion.warnings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Warnings', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            ...suggestion.warnings.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber,
                      size: 16,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(w, style: theme.textTheme.bodySmall)),
                  ],
                ),
              ),
            ),
          ],
          if (_validationErrors.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Validation Issues', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            ..._validationErrors.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 16,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        e,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _state = _ScreenState.input),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _generateRule,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Regenerate'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (widget.projectId != null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isValid ? _saveAsDraft : null,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save as Draft'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildError(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64, color: AppColors.error),
            const SizedBox(height: AppSpacing.md),
            Text('Rule Generation Failed', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _errorMessage ?? 'An unknown error occurred',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => setState(() => _state = _ScreenState.input),
                  child: const Text('Back'),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: _generateRule,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
