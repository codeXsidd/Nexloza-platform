-- Phase 11: AI Intelligence — Grok/xAI integration tables
-- Migration 00021

-- Organization-level AI API keys (BYOK)
CREATE TABLE IF NOT EXISTS ai_api_keys (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    organization_id uuid NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
    provider text NOT NULL DEFAULT 'grok',
    encrypted_key text NOT NULL,
    key_hint text,
    is_active boolean NOT NULL DEFAULT true,
    validated_at timestamptz,
    created_by uuid REFERENCES auth.users(id),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE(organization_id, provider)
);

ALTER TABLE ai_api_keys ENABLE ROW LEVEL SECURITY;

CREATE POLICY "ai_api_keys_select" ON ai_api_keys
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_api_keys.organization_id
              AND organization_members.user_id = auth.uid()
              AND organization_members.role IN ('admin', 'owner')
        )
    );

CREATE POLICY "ai_api_keys_insert" ON ai_api_keys
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_api_keys.organization_id
              AND organization_members.user_id = auth.uid()
              AND organization_members.role IN ('admin', 'owner')
        )
    );

CREATE POLICY "ai_api_keys_update" ON ai_api_keys
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_api_keys.organization_id
              AND organization_members.user_id = auth.uid()
              AND organization_members.role IN ('admin', 'owner')
        )
    );

CREATE POLICY "ai_api_keys_delete" ON ai_api_keys
    FOR DELETE USING (
        EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_api_keys.organization_id
              AND organization_members.user_id = auth.uid()
              AND organization_members.role IN ('admin', 'owner')
        )
    );

-- AI usage logs
CREATE TABLE IF NOT EXISTS ai_usage_logs (
    id bigserial PRIMARY KEY,
    organization_id uuid NOT NULL,
    project_id uuid,
    user_id uuid,
    provider text NOT NULL DEFAULT 'grok',
    model text,
    input_tokens int,
    output_tokens int,
    successful boolean NOT NULL DEFAULT true,
    latency_ms int,
    error_category text,
    created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE ai_usage_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "ai_usage_logs_select" ON ai_usage_logs
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_usage_logs.organization_id
              AND organization_members.user_id = auth.uid()
        )
    );

CREATE POLICY "ai_usage_logs_insert" ON ai_usage_logs
    FOR INSERT WITH CHECK (
        auth.uid() = user_id
        AND EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_usage_logs.organization_id
              AND organization_members.user_id = auth.uid()
        )
    );

CREATE INDEX idx_ai_usage_logs_org_created ON ai_usage_logs(organization_id, created_at);
CREATE INDEX idx_ai_usage_logs_user_created ON ai_usage_logs(user_id, created_at);

-- AI usage limits per organization
CREATE TABLE IF NOT EXISTS ai_usage_limits (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    organization_id uuid NOT NULL REFERENCES organizations(id) ON DELETE CASCADE UNIQUE,
    max_requests_per_hour int NOT NULL DEFAULT 100,
    max_requests_per_day int NOT NULL DEFAULT 1000,
    max_context_tokens int NOT NULL DEFAULT 131072,
    max_response_tokens int NOT NULL DEFAULT 131072,
    ai_enabled boolean NOT NULL DEFAULT true,
    updated_at timestamptz NOT NULL DEFAULT now(),
    updated_by uuid REFERENCES auth.users(id)
);

ALTER TABLE ai_usage_limits ENABLE ROW LEVEL SECURITY;

CREATE POLICY "ai_usage_limits_select" ON ai_usage_limits
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_usage_limits.organization_id
              AND organization_members.user_id = auth.uid()
        )
    );

CREATE POLICY "ai_usage_limits_update" ON ai_usage_limits
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_usage_limits.organization_id
              AND organization_members.user_id = auth.uid()
              AND organization_members.role IN ('admin', 'owner')
        )
    );

CREATE POLICY "ai_usage_limits_insert" ON ai_usage_limits
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM organization_members
            WHERE organization_members.organization_id = ai_usage_limits.organization_id
              AND organization_members.user_id = auth.uid()
              AND organization_members.role IN ('admin', 'owner')
        )
    );
