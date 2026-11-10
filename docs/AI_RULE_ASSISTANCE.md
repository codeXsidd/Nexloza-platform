# AI Rule Assistance

## Overview

The `RuleSuggestionService` (`lib/core/ai/rule_suggestion_service.dart`) enables AI-assisted automation rule creation via natural language. The AI suggests rules as **drafts only** — rules are never auto-published or auto-enabled.

## Architecture

```
User NL prompt → Grok AI → JSON suggestion → parseSuggestionFromAi()
  → validateSuggestion() → RuleAiScreen preview → User saves as draft
```

## Node Type Catalog — `getNodeTypeCatalog()`

Generates a complete catalog of all 39 `RuleNodeType` values across 4 categories for the AI system prompt:

| Category   | Count | Examples                                         |
|------------|-------|--------------------------------------------------|
| Trigger    | 11    | telemetryReceived, deviceOnlineTrigger, scheduledTrigger |
| Condition  | 13    | greaterThan, betweenRange, andGate, twinDesiredVsReported |
| Action     | 11    | sendCommand, raiseAlarm, clearAlarm, recordEvent  |
| Flow       | 4     | delay, conditionalBranch, merge, terminate        |

Each node entry includes: display name, description, required config keys, input/output ports with data types.

## Suggestion Parsing — `parseSuggestionFromAi()`

Parses AI-generated JSON into a `RuleSuggestion`:

```dart
class RuleSuggestion {
  final String description;
  final List<SuggestedNode> nodes;  // id, type, label, config
  final List<SuggestedEdge> edges;  // source/target node + port
  final String explanation;
  final List<String> warnings;
}
```

Handles missing/malformed fields gracefully — empty lists and empty strings for absent values.

## Validation — `validateSuggestion()`

Multi-layer validation pipeline:

1. **Node type resolution** — Each `SuggestedNode.type` must map to a valid `RuleNodeType` enum value.
2. **Config validation** — All `requiredConfigKeys` for each node type must be present and non-null.
3. **Edge reference validation** — Source/target node IDs must exist in the suggestion.
4. **Port validation** — Source output ports and target input ports must match the node type's port definitions.
5. **Graph validation** — If structural checks pass, converts to `RuleGraph` and runs `RuleGraphValidator.validate()` (checks triggers, connectivity, cycles, port types).

Returns a list of human-readable error strings. Empty list = valid suggestion.

## Graph Conversion — `suggestionToGraph()`

Converts a `RuleSuggestion` into a `RuleGraph` with auto-layout:

- Nodes grouped by category: triggers → conditions → flow → actions (top to bottom).
- Horizontal spacing of 220px between nodes in the same row.
- Vertical spacing of 120px between rows.
- Edges mapped directly from `SuggestedEdge` to `RuleEdge`.

## UI — `RuleAiScreen`

Located at `lib/features/ai_assistant/presentation/screens/rule_ai_screen.dart`.

States: `input` → `loading` → `preview` / `error`.

- User types NL description (e.g., "When temperature exceeds 35°C, raise a warning alarm").
- AI returns a structured suggestion; displayed via `RulePreviewWidget`.
- Validation errors shown inline.
- "Save as Draft" creates the rule via `RuleRepository.createRule()` + `saveGraph()` with status `draft`.

## Safety Constraints

- AI **never** auto-publishes or auto-enables rules.
- All suggestions go through `validateSuggestion()` before preview.
- The `RuleGraphValidator` catches structural issues (missing triggers, disconnected nodes, cycles).
- Users must explicitly navigate to the rule editor and publish manually.
