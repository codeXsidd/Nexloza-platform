enum BillingPlan {
  free, starter, professional, enterprise;

  String get displayName => switch (this) {
        free => 'Free',
        starter => 'Starter',
        professional => 'Professional',
        enterprise => 'Enterprise',
      };

  int get monthlyPrice => switch (this) {
        free => 0,
        starter => 29,
        professional => 99,
        enterprise => 299,
      };

  int get deviceLimit => switch (this) {
        free => 5,
        starter => 50,
        professional => 500,
        enterprise => -1,
      };

  int get apiCallsPerDay => switch (this) {
        free => 1000,
        starter => 10000,
        professional => 100000,
        enterprise => -1,
      };

  static BillingPlan fromString(String value) =>
      BillingPlan.values.firstWhere((p) => p.name == value, orElse: () => free);
}

enum BillingStatus {
  active, pastDue, canceled, trialing;

  String get displayName => switch (this) {
        active => 'Active',
        pastDue => 'Past Due',
        canceled => 'Canceled',
        trialing => 'Trialing',
      };

  static BillingStatus fromString(String value) =>
      BillingStatus.values.firstWhere((s) => s.name == value, orElse: () => active);
}

class BillingInfo {
  final String? organizationId;
  final BillingPlan plan;
  final BillingStatus status;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;
  final double? nextInvoiceAmount;

  const BillingInfo({
    this.organizationId,
    this.plan = BillingPlan.free,
    this.status = BillingStatus.active,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.nextInvoiceAmount,
  });

  factory BillingInfo.fromJson(Map<String, dynamic> json) => BillingInfo(
        organizationId: json['organization_id'] as String?,
        plan: BillingPlan.fromString(json['plan'] as String? ?? 'free'),
        status: BillingStatus.fromString(json['status'] as String? ?? 'active'),
        currentPeriodStart: json['current_period_start'] != null ? DateTime.parse(json['current_period_start'] as String) : null,
        currentPeriodEnd: json['current_period_end'] != null ? DateTime.parse(json['current_period_end'] as String) : null,
        nextInvoiceAmount: (json['next_invoice_amount'] as num?)?.toDouble(),
      );

  int get daysRemaining {
    if (currentPeriodEnd == null) return 0;
    return currentPeriodEnd!.difference(DateTime.now()).inDays;
  }
}
