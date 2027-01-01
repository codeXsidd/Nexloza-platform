<#
.SYNOPSIS
  Verifies that both Supabase ai-assistant Edge Function copies stay synchronized
  and enforce Grok as the default runtime provider with conversation ownership checks.
#>
$ErrorActionPreference = 'Stop'

$backendPath = Join-Path $PSScriptRoot '..\backend\supabase\functions\ai-assistant\index.ts'
$rootPath = Join-Path $PSScriptRoot '..\supabase\functions\ai-assistant\index.ts'

if (-not (Test-Path $backendPath)) {
  throw "Missing canonical CI copy: $backendPath"
}
if (-not (Test-Path $rootPath)) {
  throw "Missing Supabase CLI copy: $rootPath"
}

$backendHash = (Get-FileHash $backendPath -Algorithm SHA256).Hash
$rootHash = (Get-FileHash $rootPath -Algorithm SHA256).Hash

if ($backendHash -ne $rootHash) {
  throw "Drift detected between backend/supabase/functions/ai-assistant/index.ts ($backendHash) and supabase/functions/ai-assistant/index.ts ($rootHash)."
}

$content = Get-Content $backendPath -Raw
$requiredPatterns = @(
  'const selectedProvider = provider \|\| "grok";',
  'selectedProvider !== "grok"',
  '\.eq\("user_id", user\.id\)',
  'message\.length > 8000'
)

foreach ($pattern in $requiredPatterns) {
  if ($content -notmatch $pattern) {
    throw "Required AI security guard missing from ai-assistant/index.ts: $pattern"
  }
}

Write-Output "OK: ai-assistant Edge Function copies are synchronized (SHA256: $backendHash) and Grok/security guards verified."
