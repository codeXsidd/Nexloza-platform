# Phase 11 — Implementation Plan

## Grok AI Assistant, Intelligent IoT Analytics and Natural-Language Device Intelligence

### Milestones

#### 11.1 — Provider Foundation, BYOK and AI Gateway
- `AiProviderConfig` / `GrokModelConfig` — Grok-only runtime provider (no Claude runtime)
- `ByokKeyService` — org-level API key management via edge functions
- `AiGatewayService` — structured request/response with sealed `AiResponseBlock` types
- `AiUsageService` — usage tracking, budget limits, summaries
- Supabase edge functions: `ai-gateway`, `ai-save-key`, `ai-validate-key`, `ai-revoke-key`, `ai-key-info`
- Migration 21: `ai_api_keys`, `ai_usage_logs`, `ai_usage_limits` tables with RLS
- AI Settings screen with BYOK key management UI

#### 11.2 — AI Assistant Chat
- Enhanced `AiChatNotifier` with context awareness and provider status
- `ChatMessage` with structured `blocks` field for rich responses
- `AiContextSelector` bottom sheet for switching context types
- `AiStatusBadge` widget showing provider health
- Suggested prompts per context type (6 context types)

#### 11.3 — Natural-Language IoT Queries and Telemetry Analytics
- `AiQueryEngine` with 19 typed `AiQueryOperation` values — no raw SQL
- `AiQueryPlan` parsed from AI response with clamped limits (max 500 records, 30-day range)
- `TelemetryAnalyzer` — linear regression trends, z-score anomaly detection, device health scoring, linear extrapolation forecasting
- `AiContextService` — bounded context assembly from device/telemetry/alarm/twin/rule repos

#### 11.4 — Alarm and Digital Twin Intelligence
- `AlarmIntelligenceService` — alarm explanation context, pattern summaries, incident summaries
- `TwinIntelligenceService` — mismatch diagnostics, pending/failed command context, suggested diagnostics

#### 11.5 — AI-Assisted Automation
- `RuleSuggestionService` — node type catalog generation, suggestion validation against real graph schema, suggestion-to-RuleGraph conversion
- `RuleAiScreen` — NL rule input, preview, validation, save-as-draft
- `RulePreviewWidget` — compact graph preview grouped by category
- `AiActionCard` — confirmation state machine for AI-suggested actions

#### 11.6 — Tests, Quality Gates, Documentation
- 977 tests passing (98 new Phase 11 tests)
- dart format, flutter analyze (0 issues), APK build, web build
- 12 documentation files

### Key Decisions

| Decision | Rationale |
|---|---|
| Grok-only runtime provider | Phase 11 spec requires xAI/Grok; Claude is dev tooling only |
| BYOK via edge functions | API keys never reach Flutter client; stored server-side with RLS |
| Typed query operations (not SQL) | 19 allowlisted operations dispatched to typed repository calls |
| Statistical telemetry analysis | Linear regression for trends, z-score for anomalies — no ML dependencies |
| Rule suggestion with graph validation | AI output validated against real `RuleGraphValidator` before user sees it |
| Read-only assistant | AI cannot publish rules, send commands, or modify state without explicit user approval |
| Bounded context payloads | Limits on devices, telemetry, and alarms prevent context overflow |

### Files Created

| Category | Files |
|---|---|
| Core AI services | `ai_provider_config.dart`, `byok_key_service.dart`, `ai_gateway_service.dart`, `ai_context_service.dart`, `ai_usage_service.dart`, `ai_query_engine.dart`, `telemetry_analyzer.dart`, `alarm_intelligence_service.dart`, `twin_intelligence_service.dart`, `rule_suggestion_service.dart`, `ai.dart` |
| Screens | `ai_settings_screen.dart`, `rule_ai_screen.dart` |
| Widgets | `ai_context_selector.dart`, `ai_status_badge.dart`, `rule_preview_widget.dart`, `ai_action_card.dart` |
| Edge functions | `ai-gateway`, `ai-save-key`, `ai-validate-key`, `ai-revoke-key`, `ai-key-info` |
| Migration | `00021_ai_intelligence.sql` |
