import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/rule_engine/domain/entities/rule_graph.dart';
import '../../features/rule_engine/domain/entities/rule_node_type.dart';
import '../../features/rule_engine/domain/entities/rule_validation.dart';

class SuggestedNode {
  final String id;
  final String type;
  final String label;
  final Map<String, dynamic> config;

  const SuggestedNode({
    required this.id,
    required this.type,
    required this.label,
    this.config = const {},
  });

  factory SuggestedNode.fromJson(Map<String, dynamic> json) {
    return SuggestedNode(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      label: json['label'] as String? ?? '',
      config: json['config'] is Map
          ? Map<String, dynamic>.from(json['config'] as Map)
          : {},
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'label': label,
    'config': config,
  };
}

class SuggestedEdge {
  final String id;
  final String sourceNodeId;
  final String sourcePort;
  final String targetNodeId;
  final String targetPort;

  const SuggestedEdge({
    required this.id,
    required this.sourceNodeId,
    required this.sourcePort,
    required this.targetNodeId,
    required this.targetPort,
  });

  factory SuggestedEdge.fromJson(Map<String, dynamic> json) {
    return SuggestedEdge(
      id: json['id'] as String? ?? '',
      sourceNodeId: json['source_node_id'] as String? ?? '',
      sourcePort: json['source_port'] as String? ?? '',
      targetNodeId: json['target_node_id'] as String? ?? '',
      targetPort: json['target_port'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'source_node_id': sourceNodeId,
    'source_port': sourcePort,
    'target_node_id': targetNodeId,
    'target_port': targetPort,
  };
}

class RuleSuggestion {
  final String description;
  final List<SuggestedNode> nodes;
  final List<SuggestedEdge> edges;
  final String explanation;
  final List<String> warnings;

  const RuleSuggestion({
    required this.description,
    required this.nodes,
    required this.edges,
    required this.explanation,
    this.warnings = const [],
  });

  Map<String, dynamic> toJson() => {
    'description': description,
    'nodes': nodes.map((n) => n.toJson()).toList(),
    'edges': edges.map((e) => e.toJson()).toList(),
    'explanation': explanation,
    'warnings': warnings,
  };
}

class RuleSuggestionService {
  const RuleSuggestionService();

  String getNodeTypeCatalog() {
    final buffer = StringBuffer();
    buffer.writeln('# NexIoza Rule Engine Node Types');
    buffer.writeln();

    for (final category in RuleNodeCategory.values) {
      buffer.writeln('## ${category.displayName}');
      buffer.writeln();

      final nodes = RuleNodeType.values
          .where((n) => n.category == category)
          .toList();

      for (final node in nodes) {
        buffer.writeln('### ${node.name}');
        buffer.writeln('- Display Name: ${node.displayName}');
        buffer.writeln('- Description: ${node.description}');

        if (node.requiredConfigKeys.isNotEmpty) {
          buffer.writeln(
            '- Required Config: ${node.requiredConfigKeys.join(', ')}',
          );
        }

        if (node.inputPorts.isNotEmpty) {
          final ports = node.inputPorts
              .map((p) => '${p.id} (${p.dataType.name})')
              .join(', ');
          buffer.writeln('- Input Ports: $ports');
        }

        if (node.outputPorts.isNotEmpty) {
          final ports = node.outputPorts
              .map((p) => '${p.id} (${p.dataType.name})')
              .join(', ');
          buffer.writeln('- Output Ports: $ports');
        }

        buffer.writeln();
      }
    }

    return buffer.toString();
  }

  List<String> validateSuggestion(RuleSuggestion suggestion) {
    final errors = <String>[];

    for (final node in suggestion.nodes) {
      final nodeType = _resolveNodeType(node.type);
      if (nodeType == null) {
        errors.add('Unknown node type: "${node.type}"');
        continue;
      }

      for (final key in nodeType.requiredConfigKeys) {
        if (!node.config.containsKey(key) || node.config[key] == null) {
          errors.add(
            '${nodeType.displayName} (${node.id}): missing required config "$key"',
          );
        }
      }
    }

    final nodeIds = suggestion.nodes.map((n) => n.id).toSet();
    for (final edge in suggestion.edges) {
      if (!nodeIds.contains(edge.sourceNodeId)) {
        errors.add(
          'Edge ${edge.id}: source node "${edge.sourceNodeId}" not found',
        );
      }
      if (!nodeIds.contains(edge.targetNodeId)) {
        errors.add(
          'Edge ${edge.id}: target node "${edge.targetNodeId}" not found',
        );
      }

      final sourceNode = suggestion.nodes
          .where((n) => n.id == edge.sourceNodeId)
          .firstOrNull;
      if (sourceNode != null) {
        final sourceType = _resolveNodeType(sourceNode.type);
        if (sourceType != null) {
          final validPorts = sourceType.outputPorts.map((p) => p.id).toSet();
          if (!validPorts.contains(edge.sourcePort)) {
            errors.add(
              '${sourceType.displayName}: invalid output port "${edge.sourcePort}"',
            );
          }
        }
      }

      final targetNode = suggestion.nodes
          .where((n) => n.id == edge.targetNodeId)
          .firstOrNull;
      if (targetNode != null) {
        final targetType = _resolveNodeType(targetNode.type);
        if (targetType != null) {
          final validPorts = targetType.inputPorts.map((p) => p.id).toSet();
          if (!validPorts.contains(edge.targetPort)) {
            errors.add(
              '${targetType.displayName}: invalid input port "${edge.targetPort}"',
            );
          }
        }
      }
    }

    if (errors.isNotEmpty) return errors;

    final graph = suggestionToGraph(suggestion);
    const validator = RuleGraphValidator();
    final graphErrors = validator.validate(graph);
    errors.addAll(graphErrors.map((e) => e.toString()));

    return errors;
  }

  RuleGraph suggestionToGraph(RuleSuggestion suggestion) {
    final triggerNodes = <SuggestedNode>[];
    final conditionNodes = <SuggestedNode>[];
    final actionNodes = <SuggestedNode>[];
    final flowNodes = <SuggestedNode>[];

    for (final node in suggestion.nodes) {
      final nodeType = _resolveNodeType(node.type);
      if (nodeType == null) continue;
      switch (nodeType.category) {
        case RuleNodeCategory.trigger:
          triggerNodes.add(node);
        case RuleNodeCategory.condition:
          conditionNodes.add(node);
        case RuleNodeCategory.action:
          actionNodes.add(node);
        case RuleNodeCategory.flow:
          flowNodes.add(node);
      }
    }

    const baseX = 200.0;
    const yStep = 120.0;
    var currentY = 50.0;

    final ruleNodes = <RuleNode>[];

    for (var i = 0; i < triggerNodes.length; i++) {
      final sn = triggerNodes[i];
      ruleNodes.add(
        RuleNode(
          id: sn.id,
          type: _resolveNodeType(sn.type)!,
          position: Offset(baseX + i * 220, currentY),
          config: sn.config,
          label: sn.label,
        ),
      );
    }
    if (triggerNodes.isNotEmpty) currentY += yStep;

    for (var i = 0; i < conditionNodes.length; i++) {
      final sn = conditionNodes[i];
      ruleNodes.add(
        RuleNode(
          id: sn.id,
          type: _resolveNodeType(sn.type)!,
          position: Offset(baseX + i * 220, currentY),
          config: sn.config,
          label: sn.label,
        ),
      );
    }
    if (conditionNodes.isNotEmpty) currentY += yStep;

    for (var i = 0; i < flowNodes.length; i++) {
      final sn = flowNodes[i];
      ruleNodes.add(
        RuleNode(
          id: sn.id,
          type: _resolveNodeType(sn.type)!,
          position: Offset(baseX + i * 220, currentY),
          config: sn.config,
          label: sn.label,
        ),
      );
    }
    if (flowNodes.isNotEmpty) currentY += yStep;

    for (var i = 0; i < actionNodes.length; i++) {
      final sn = actionNodes[i];
      ruleNodes.add(
        RuleNode(
          id: sn.id,
          type: _resolveNodeType(sn.type)!,
          position: Offset(baseX + i * 220, currentY),
          config: sn.config,
          label: sn.label,
        ),
      );
    }

    final ruleEdges = suggestion.edges
        .map(
          (e) => RuleEdge(
            id: e.id,
            sourceNodeId: e.sourceNodeId,
            sourcePort: e.sourcePort,
            targetNodeId: e.targetNodeId,
            targetPort: e.targetPort,
          ),
        )
        .toList();

    return RuleGraph(
      schemaVersion: currentGraphSchemaVersion,
      nodes: ruleNodes,
      edges: ruleEdges,
    );
  }

  RuleSuggestion parseSuggestionFromAi(Map<String, dynamic> json) {
    final nodesList = json['nodes'] as List? ?? [];
    final edgesList = json['edges'] as List? ?? [];
    final warningsList = json['warnings'] as List? ?? [];

    return RuleSuggestion(
      description: json['description'] as String? ?? '',
      nodes: nodesList
          .map((n) => SuggestedNode.fromJson(n as Map<String, dynamic>))
          .toList(),
      edges: edgesList
          .map((e) => SuggestedEdge.fromJson(e as Map<String, dynamic>))
          .toList(),
      explanation: json['explanation'] as String? ?? '',
      warnings: warningsList.map((w) => w.toString()).toList(),
    );
  }

  List<String> getExamplePrompts() => const [
    'When soil moisture falls below 30%, activate the irrigation pump',
    'If temperature exceeds 35°C, turn on the fan and raise a warning alarm',
    'When a device goes offline, send a notification and log the event',
    'If humidity is above 80% AND temperature is above 30°C, activate cooling',
    'When power consumption exceeds 500W during night hours, raise a high-severity alarm',
  ];

  RuleNodeType? _resolveNodeType(String typeName) {
    for (final t in RuleNodeType.values) {
      if (t.name == typeName || t.dbValue == typeName) return t;
    }
    return null;
  }
}

final ruleSuggestionServiceProvider = Provider<RuleSuggestionService>((ref) {
  return const RuleSuggestionService();
});
