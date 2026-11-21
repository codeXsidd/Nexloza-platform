import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/sdk_entity.dart';

class SdkPortalScreen extends StatefulWidget {
  const SdkPortalScreen({super.key});

  @override
  State<SdkPortalScreen> createState() => _SdkPortalScreenState();
}

class _SdkPortalScreenState extends State<SdkPortalScreen> {
  SdkLanguage _selected = SdkLanguage.dart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);

    return Scaffold(
      appBar: AppBar(title: const Text('Developer SDK')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.sm),
        children: [
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quick Start',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  AppSpacing.verticalSm,
                  _StepRow(
                    number: 1,
                    text: 'Install the SDK for your language',
                  ),
                  _StepRow(number: 2, text: 'Configure with your API key'),
                  _StepRow(number: 3, text: 'Connect and start building'),
                ],
              ),
            ),
          ),
          AppSpacing.verticalMd,
          Text('Choose your language', style: theme.textTheme.titleMedium),
          AppSpacing.verticalSm,
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1.3,
            ),
            itemCount: SdkLanguage.values.length,
            itemBuilder: (context, index) {
              final lang = SdkLanguage.values[index];
              final isSelected = lang == _selected;
              return _LanguageCard(
                language: lang,
                isSelected: isSelected,
                onTap: () => setState(() => _selected = lang),
              );
            },
          ),
          AppSpacing.verticalLg,
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_selected.displayName} — Install',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy, size: 18),
                tooltip: 'Copy install command',
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: _selected.installCommand),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied to clipboard')),
                  );
                },
              ),
            ],
          ),
          AppSpacing.verticalXs,
          Container(
            width: double.infinity,
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            ),
            child: SelectableText(
              _selected.installCommand,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          ),
          AppSpacing.verticalLg,
          Text(
            '${_selected.displayName} — Quick Start',
            style: theme.textTheme.titleMedium,
          ),
          AppSpacing.verticalSm,
          Container(
            width: double.infinity,
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            ),
            child: Stack(
              children: [
                SelectableText(
                  _selected.quickStartSnippet,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    height: 1.5,
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    icon: const Icon(Icons.copy, size: 16),
                    tooltip: 'Copy snippet',
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: _selected.quickStartSnippet),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Copied to clipboard')),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.verticalLg,
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final int number;
  final String text;
  const _StepRow({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: theme.colorScheme.onPrimaryContainer.withAlpha(40),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  final SdkLanguage language;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageCard({
    required this.language,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: isSelected
            ? BorderSide(color: AppColors.primary, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                language.icon,
                size: 32,
                color: isSelected
                    ? AppColors.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              AppSpacing.verticalSm,
              Text(
                language.displayName,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isSelected
                      ? AppColors.primary
                      : theme.colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              Text(
                '.${language.fileExtension}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
