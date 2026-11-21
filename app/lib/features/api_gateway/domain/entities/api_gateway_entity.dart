enum ApiEndpointMethod {
  get,
  post,
  put,
  patch,
  delete;

  String get displayName => name.toUpperCase();

  static ApiEndpointMethod fromString(String value) {
    return ApiEndpointMethod.values.firstWhere(
      (m) => m.name == value.toLowerCase(),
      orElse: () => ApiEndpointMethod.get,
    );
  }
}

enum ApiEndpointStatus {
  active,
  deprecated,
  disabled;

  String get displayName => switch (this) {
        active => 'Active',
        deprecated => 'Deprecated',
        disabled => 'Disabled',
      };

  static ApiEndpointStatus fromString(String value) {
    return ApiEndpointStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => ApiEndpointStatus.active,
    );
  }
}

class ApiEndpoint {
  final String id;
  final String path;
  final ApiEndpointMethod method;
  final String? description;
  final String version;
  final ApiEndpointStatus status;
  final bool requiresAuth;
  final int? rateLimit;
  final DateTime createdAt;

  const ApiEndpoint({
    required this.id,
    required this.path,
    required this.method,
    this.description,
    this.version = 'v1',
    this.status = ApiEndpointStatus.active,
    this.requiresAuth = true,
    this.rateLimit,
    required this.createdAt,
  });

  factory ApiEndpoint.fromJson(Map<String, dynamic> json) {
    return ApiEndpoint(
      id: json['id'] as String,
      path: json['path'] as String,
      method: ApiEndpointMethod.fromString(json['method'] as String),
      description: json['description'] as String?,
      version: json['version'] as String? ?? 'v1',
      status: ApiEndpointStatus.fromString(json['status'] as String? ?? 'active'),
      requiresAuth: json['requires_auth'] as bool? ?? true,
      rateLimit: json['rate_limit'] as int?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

enum RateLimitTier {
  free(10, 1000),
  basic(60, 10000),
  pro(300, 100000),
  unlimited(-1, -1);

  final int requestsPerMinute;
  final int requestsPerDay;

  const RateLimitTier(this.requestsPerMinute, this.requestsPerDay);

  String get displayName => switch (this) {
        free => 'Free',
        basic => 'Basic',
        pro => 'Pro',
        unlimited => 'Unlimited',
      };

  bool get isUnlimited => this == unlimited;
}

class ApiUsageLog {
  final String id;
  final String apiKeyId;
  final String endpoint;
  final String method;
  final int statusCode;
  final int? responseTimeMs;
  final String? ipAddress;
  final DateTime createdAt;

  const ApiUsageLog({
    required this.id,
    required this.apiKeyId,
    required this.endpoint,
    required this.method,
    required this.statusCode,
    this.responseTimeMs,
    this.ipAddress,
    required this.createdAt,
  });

  factory ApiUsageLog.fromJson(Map<String, dynamic> json) {
    return ApiUsageLog(
      id: json['id'] as String,
      apiKeyId: json['api_key_id'] as String,
      endpoint: json['endpoint'] as String,
      method: json['method'] as String,
      statusCode: json['status_code'] as int,
      responseTimeMs: json['response_time_ms'] as int?,
      ipAddress: json['ip_address'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}
