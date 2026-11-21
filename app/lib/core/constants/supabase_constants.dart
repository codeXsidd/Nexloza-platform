abstract final class SupabaseConstants {
  static const String profilesTable = 'profiles';
  static const String organizationsTable = 'organizations';
  static const String organizationMembersTable = 'organization_members';
  static const String projectsTable = 'projects';
  static const String projectMembersTable = 'project_members';
  static const String devicesTable = 'devices';
  static const String deviceCredentialsTable = 'device_credentials';
  static const String deviceGroupsTable = 'device_groups';
  static const String deviceConnectionsTable = 'device_connections';
  static const String sensorDefinitionsTable = 'sensor_definitions';
  static const String actuatorDefinitionsTable = 'actuator_definitions';
  static const String telemetryTable = 'telemetry';
  static const String deviceCommandsTable = 'device_commands';
  static const String commandResultsTable = 'command_results';
  static const String dashboardsTable = 'dashboards';
  static const String dashboardWidgetsTable = 'dashboard_widgets';
  static const String automationsTable = 'automations';
  static const String automationTriggersTable = 'automation_triggers';
  static const String automationConditionsTable = 'automation_conditions';
  static const String automationActionsTable = 'automation_actions';
  static const String automationExecutionsTable = 'automation_executions';
  static const String scenesTable = 'scenes';
  static const String sceneActionsTable = 'scene_actions';
  static const String notificationsTable = 'notifications';
  static const String deviceEventsTable = 'device_events';
  static const String integrationsTable = 'integrations';
  static const String integrationCredentialsTable = 'integration_credentials';
  static const String aiConversationsTable = 'ai_conversations';
  static const String aiMessagesTable = 'ai_messages';
  static const String firmwareVersionsTable = 'firmware_versions';
  static const String otaDeploymentsTable = 'ota_deployments';
  static const String auditLogsTable = 'audit_logs';
  static const String aiApiKeysTable = 'ai_api_keys';
  static const String aiUsageLogsTable = 'ai_usage_logs';
  static const String aiUsageLimitsTable = 'ai_usage_limits';

  // Phase 12: Voice / External Assistant tables
  static const String externalAccountLinksTable = 'external_account_links';
  static const String externalDeviceMappingsTable = 'external_device_mappings';
  static const String voiceCommandLogTable = 'voice_command_log';
  static const String oauthAuthorizationCodesTable =
      'oauth_authorization_codes';

  // Phase 13: Fleet Management tables
  static const String deviceGroupMembersTable = 'device_group_members';
  static const String deviceLocationsTable = 'device_locations';
  static const String geofenceZonesTable = 'geofence_zones';
  static const String telemetryAggregationsTable = 'telemetry_aggregations';
  static const String dataExportsTable = 'data_exports';

  // Phase 15: Data Pipeline & Provisioning tables
  static const String dataPipelinesTable = 'data_pipelines';
  static const String provisioningRequestsTable = 'provisioning_requests';
  static const String provisioningTemplatesTable = 'provisioning_templates';

  // Phase 16: RBAC, Usage & Billing tables
  static const String roleAssignmentsTable = 'role_assignments';
  static const String usageRecordsTable = 'usage_records';
  static const String billingInfoTable = 'billing_info';

  // Phase 17: Push Notifications & Scheduling tables
  static const String pushNotificationsTable = 'push_notifications';
  static const String deviceTokensTable = 'device_tokens';
  static const String scheduledTasksTable = 'scheduled_tasks';
  static const String scheduleExecutionsTable = 'schedule_executions';

  // Phase 18: API Gateway tables
  static const String apiEndpointsTable = 'api_endpoints';
  static const String apiUsageLogsTable = 'api_usage_logs';

  // Phase 19: Security & GDPR tables
  static const String userSessionsTable = 'user_sessions';
  static const String gdprRequestsTable = 'gdpr_requests';

  static const String avatarsBucket = 'avatars';
  static const String projectImagesBucket = 'project-images';
  static const String firmwareBucket = 'firmware';
}
