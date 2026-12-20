// Plain Dart classes and enums used by the whole app.
// Business rules that belong to the data (risk level, labels) live here.

/// The three roles. The role decides what a user may do.
enum UserRole {
  securityLead('Security Lead'),
  socAnalyst('SOC Analyst'),
  platformEngineer('Platform Engineer');

  const UserRole(this.label);
  final String label;
}

class AppUser {
  final String name;
  final String email;
  final String password;
  final UserRole role;

  const AppUser({
    required this.name,
    required this.email,
    required this.password,
    required this.role,
  });

  /// Only the Security Lead may approve or reject response actions.
  bool get canDecide => role == UserRole.securityLead;

  /// Lead and analyst may work on alerts. Engineers are read-only.
  bool get canTriage => role != UserRole.platformEngineer;

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

/// Alert severity, from most to least urgent.
enum Severity {
  critical('Critical', 4),
  high('High', 3),
  medium('Medium', 2),
  low('Low', 1);

  const Severity(this.label, this.weight);
  final String label;
  final int weight;
}

/// Where an alert is in the analyst workflow.
enum AlertStatus {
  open('Open'),
  acknowledged('Acknowledged'),
  escalated('Escalated'),
  falsePositive('False positive');

  const AlertStatus(this.label);
  final String label;
}

/// Which GhostTrace component raised the alert.
enum DetectionSource {
  falco('Falco rule'),
  isolationForest('Isolation Forest'),
  autoencoder('Autoencoder'),
  lstm('LSTM sequence model'),
  llm('LLM reasoner');

  const DetectionSource(this.label);
  final String label;
}

/// One key/value line of evidence (process, user, command line, ...).
class Evidence {
  final String label;
  final String value;
  const Evidence(this.label, this.value);
}

class SecurityAlert {
  final String id;
  final String title;
  final String description;
  final Severity severity;
  final DetectionSource source;
  final String mitreId;
  final String mitreName;
  final String hostId;
  final double confidence; // 0.0 - 1.0
  final List<Evidence> evidence;
  DateTime raisedAt;
  AlertStatus status;
  String? note;

  SecurityAlert({
    required this.id,
    required this.title,
    required this.description,
    required this.severity,
    required this.source,
    required this.mitreId,
    required this.mitreName,
    required this.hostId,
    required this.confidence,
    required this.evidence,
    required this.raisedAt,
    this.status = AlertStatus.open,
    this.note,
  });

  bool get isOpen => status == AlertStatus.open;
}

/// Containment state of a monitored host.
enum HostState {
  healthy('Healthy'),
  suspicious('Suspicious'),
  contained('Contained');

  const HostState(this.label);
  final String label;
}

class MonitoredHost {
  final String id;
  final String hostname;
  final String role;
  final String os;
  final String ip;
  final List<int> riskHistory; // 0 - 100, newest last
  bool isolated;
  bool pinned;

  MonitoredHost({
    required this.id,
    required this.hostname,
    required this.role,
    required this.os,
    required this.ip,
    required List<int> riskHistory,
    this.isolated = false,
    this.pinned = false,
  }) : riskHistory = List<int>.of(riskHistory);

  int get risk => riskHistory.last;

  /// Zero-trust rule: a host that is isolated is Contained, otherwise the
  /// risk score decides.
  HostState get state {
    if (isolated) return HostState.contained;
    if (risk >= 50) return HostState.suspicious;
    return HostState.healthy;
  }

  void addRisk(int value) {
    riskHistory.add(value.clamp(0, 100));
    if (riskHistory.length > 8) riskHistory.removeAt(0);
  }
}

/// The kinds of automated response the Governance Agent can request.
enum ResponseType {
  isolateHost('Isolate host'),
  killProcess('Kill process tree'),
  revokeCredentials('Revoke service credentials'),
  blockEgress('Block outbound traffic');

  const ResponseType(this.label);
  final String label;
}

enum ApprovalStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  const ApprovalStatus(this.label);
  final String label;
}

class ApprovalRequest {
  final String id;
  final ResponseType type;
  final String hostId;
  final String requestedBy;
  final String reason;
  final DateTime requestedAt;
  ApprovalStatus status;
  String? decidedBy;
  String? decisionNote;
  DateTime? decidedAt;

  ApprovalRequest({
    required this.id,
    required this.type,
    required this.hostId,
    required this.requestedBy,
    required this.reason,
    required this.requestedAt,
    this.status = ApprovalStatus.pending,
    this.decidedBy,
    this.decisionNote,
    this.decidedAt,
  });

  bool get isPending => status == ApprovalStatus.pending;
}

/// One technique of an emulated attack chain and whether it was detected.
class EmulatedTechnique {
  final String mitreId;
  final String name;
  final bool detected;
  final String? detectedBy;
  const EmulatedTechnique(this.mitreId, this.name, this.detected,
      [this.detectedBy]);
}

/// A red-team (offensive emulation agent) operation.
class EmulationRun {
  final String id;
  final String name;
  final String profile;
  final String finishedAgo;
  final List<EmulatedTechnique> techniques;

  const EmulationRun({
    required this.id,
    required this.name,
    required this.profile,
    required this.finishedAgo,
    required this.techniques,
  });

  int get detectedCount => techniques.where((t) => t.detected).length;

  /// Detection coverage as a value between 0.0 and 1.0.
  double get coverage =>
      techniques.isEmpty ? 0 : detectedCount / techniques.length;
}

/// Health of one part of the telemetry pipeline.
class PipelineStage {
  final String name;
  final String detail;
  String value;
  bool healthy;

  PipelineStage({
    required this.name,
    required this.detail,
    required this.value,
    this.healthy = true,
  });
}

/// One line of the personal activity log (who did what, when).
class ActivityEntry {
  final String user;
  final String action;
  final DateTime time;
  const ActivityEntry(this.user, this.action, this.time);
}
