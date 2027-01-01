-- Phase 12: Voice Control and External Assistant Integration Tables

-- External assistant account links (Alexa, Google Home)
CREATE TABLE IF NOT EXISTS external_account_links (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  organization_id UUID NOT NULL,
  provider TEXT NOT NULL CHECK (provider IN ('alexa', 'google_home')),
  external_user_id TEXT,
  access_token_hash TEXT,
  refresh_token_encrypted TEXT,
  token_expires_at TIMESTAMPTZ,
  scopes TEXT[],
  is_active BOOLEAN DEFAULT true,
  linked_at TIMESTAMPTZ DEFAULT now(),
  last_sync_at TIMESTAMPTZ,
  unlinked_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(user_id, provider)
);

-- External device mappings
CREATE TABLE IF NOT EXISTS external_device_mappings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  link_id UUID NOT NULL REFERENCES external_account_links(id) ON DELETE CASCADE,
  device_id UUID NOT NULL,
  external_endpoint_id TEXT NOT NULL,
  provider TEXT NOT NULL CHECK (provider IN ('alexa', 'google_home')),
  capabilities JSONB DEFAULT '[]',
  is_enabled BOOLEAN DEFAULT true,
  last_state_report_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(link_id, device_id),
  UNIQUE(provider, external_endpoint_id)
);

-- Voice command audit log
CREATE TABLE IF NOT EXISTS voice_command_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id),
  device_id UUID,
  source TEXT NOT NULL CHECK (source IN ('native_voice', 'alexa', 'google_home')),
  intent_type TEXT,
  command_type TEXT,
  payload JSONB,
  result_status TEXT,
  result_message TEXT,
  command_id UUID,
  latency_ms INTEGER,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- OAuth authorization codes (short-lived)
CREATE TABLE IF NOT EXISTS oauth_authorization_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT NOT NULL UNIQUE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  client_id TEXT NOT NULL,
  redirect_uri TEXT NOT NULL,
  scope TEXT,
  expires_at TIMESTAMPTZ NOT NULL,
  used BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Row Level Security
ALTER TABLE external_account_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE external_device_mappings ENABLE ROW LEVEL SECURITY;
ALTER TABLE voice_command_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE oauth_authorization_codes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own external links"
  ON external_account_links FOR ALL
  USING (auth.uid() = user_id);

CREATE POLICY "Users can view own device mappings"
  ON external_device_mappings FOR ALL
  USING (link_id IN (SELECT id FROM external_account_links WHERE user_id = auth.uid()));

CREATE POLICY "Users can view own voice logs"
  ON voice_command_log FOR ALL
  USING (auth.uid() = user_id);

CREATE POLICY "Users can manage own auth codes"
  ON oauth_authorization_codes FOR ALL
  USING (auth.uid() = user_id);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_external_links_user ON external_account_links(user_id);
CREATE INDEX IF NOT EXISTS idx_external_links_provider ON external_account_links(provider, is_active);
CREATE INDEX IF NOT EXISTS idx_device_mappings_device ON external_device_mappings(device_id);
CREATE INDEX IF NOT EXISTS idx_device_mappings_endpoint ON external_device_mappings(provider, external_endpoint_id);
CREATE INDEX IF NOT EXISTS idx_voice_log_user ON voice_command_log(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_oauth_codes_code ON oauth_authorization_codes(code) WHERE NOT used;
