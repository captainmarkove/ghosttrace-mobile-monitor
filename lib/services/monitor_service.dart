import 'dart:math';

import '../data/demo_data.dart';
import '../models/models.dart';

/// All dashboard data and every action a user can take.
/// Screens never touch the lists directly; they call this class, so the demo
/// dataset can later be replaced by the real GhostTrace feed in one place.
class MonitorService {
  MonitorService._() {
    _load();
  }

  static final MonitorService instance = MonitorService._();

  late List<MonitoredHost> hosts;
  late List<SecurityAlert> alerts;
  late List<ApprovalRequest> approvals;
  late List<EmulationRun> emulationRuns;
  late List<PipelineStage> pipeline;
  late List<SecurityAlert> _incoming;
  final List<ActivityEntry> _activity = [];

  Random _random = Random(11);
  int _syncCount = 0;
  int _nextApproval = 306;
  bool liveSync = true;
  DateTime lastSync = DateTime.now();

  void _load() {
    hosts = buildHosts();
    alerts = buildAlerts();
    approvals = buildApprovals();
    emulationRuns = buildEmulationRuns();
    pipeline = buildPipeline();
    _incoming = buildIncomingAlerts();
    _activity.clear();
    _random = Random(11);
    _syncCount = 0;
    _nextApproval = 306;
    liveSync = true;
    lastSync = DateTime.now();
  }

  /// Puts the demo data back to its starting state (used by the tests).
  void reset() => _load();

  // ------------------------------------------------------------------ lookups

  MonitoredHost hostById(String id) => hosts.firstWhere((h) => h.id == id);

  List<SecurityAlert> alertsForHost(String hostId) {
    final list = alerts.where((a) => a.hostId == hostId).toList();
    list.sort((a, b) => b.raisedAt.compareTo(a.raisedAt));
    return list;
  }

  // ---------------------------------------------------------- summary numbers

  int get openAlertCount => alerts.where((a) => a.isOpen).length;

  int get criticalOpenCount =>
      alerts.where((a) => a.isOpen && a.severity == Severity.critical).length;

  int get pendingApprovalCount => approvals.where((r) => r.isPending).length;

  int countHosts(HostState state) =>
      hosts.where((h) => h.state == state).length;

  /// Average risk of all hosts, rounded.
  int get averageRisk {
    if (hosts.isEmpty) return 0;
    final total = hosts.fold<int>(0, (sum, h) => sum + h.risk);
    return (total / hosts.length).round();
  }

  /// Overall status line shown at the top of the overview.
  String get overallStatus {
    if (criticalOpenCount > 0 || countHosts(HostState.contained) > 0) {
      return 'Action needed';
    }
    if (countHosts(HostState.suspicious) > 0) return 'Watch';
    return 'All clear';
  }

  /// Hosts that need attention: not healthy, highest risk first.
  List<MonitoredHost> get attentionHosts {
    final list = hosts.where((h) => h.state != HostState.healthy).toList();
    list.sort((a, b) => b.risk.compareTo(a.risk));
    return list;
  }

  /// Average detection coverage of all emulated attack runs (0.0 - 1.0).
  double get overallCoverage {
    var total = 0;
    var detected = 0;
    for (final run in emulationRuns) {
      total += run.techniques.length;
      detected += run.detectedCount;
    }
    return total == 0 ? 0 : detected / total;
  }

  // ------------------------------------------------------------ search / filter

  List<MonitoredHost> searchHosts({
    String query = '',
    HostState? state,
    bool pinnedOnly = false,
  }) {
    final text = query.trim().toLowerCase();
    final list = hosts.where((h) {
      if (state != null && h.state != state) return false;
      if (pinnedOnly && !h.pinned) return false;
      if (text.isEmpty) return true;
      return h.hostname.contains(text) ||
          h.ip.contains(text) ||
          h.role.toLowerCase().contains(text);
    }).toList();
    list.sort((a, b) => b.risk.compareTo(a.risk));
    return list;
  }

  List<SecurityAlert> filterAlerts(
      {Severity? severity, bool openOnly = false}) {
    final list = alerts.where((a) {
      if (severity != null && a.severity != severity) return false;
      if (openOnly && !a.isOpen) return false;
      return true;
    }).toList();
    list.sort((a, b) {
      final bySeverity = b.severity.weight.compareTo(a.severity.weight);
      if (bySeverity != 0) return bySeverity;
      return b.raisedAt.compareTo(a.raisedAt);
    });
    return list;
  }

  // ------------------------------------------------------------------ actions

  void acknowledgeAlert(SecurityAlert alert, String note, AppUser user) {
    alert.status = AlertStatus.acknowledged;
    alert.note = note.trim();
    _log(user, 'Acknowledged ${alert.id}');
  }

  void markFalsePositive(SecurityAlert alert, AppUser user) {
    alert.status = AlertStatus.falsePositive;
    alert.note = 'Marked as false positive by ${user.name}.';
    _log(user, 'Marked ${alert.id} as false positive');
  }

  /// Escalating an alert creates a pending request to isolate the host.
  ApprovalRequest escalateAlert(SecurityAlert alert, AppUser user) {
    alert.status = AlertStatus.escalated;
    alert.note = 'Escalated by ${user.name}.';
    final request = _newRequest(
      type: ResponseType.isolateHost,
      hostId: alert.hostId,
      reason: 'Escalated from ${alert.id}: ${alert.title}.',
      user: user,
    );
    _log(user, 'Escalated ${alert.id} (${request.id})');
    return request;
  }

  ApprovalRequest requestResponse({
    required MonitoredHost host,
    required ResponseType type,
    required String reason,
    required AppUser user,
  }) {
    final request = _newRequest(
      type: type,
      hostId: host.id,
      reason: reason.trim(),
      user: user,
    );
    _log(user, 'Requested "${type.label}" on ${host.hostname}');
    return request;
  }

  ApprovalRequest _newRequest({
    required ResponseType type,
    required String hostId,
    required String reason,
    required AppUser user,
  }) {
    final request = ApprovalRequest(
      id: 'AR-$_nextApproval',
      type: type,
      hostId: hostId,
      requestedBy: user.name,
      reason: reason,
      requestedAt: DateTime.now(),
    );
    _nextApproval++;
    approvals.insert(0, request);
    return request;
  }

  /// Only the Security Lead can decide. Returns false when not allowed.
  bool approve(ApprovalRequest request, AppUser user, {String? note}) {
    if (!user.canDecide || !request.isPending) return false;
    request.status = ApprovalStatus.approved;
    request.decidedBy = user.name;
    request.decidedAt = DateTime.now();
    request.decisionNote =
        (note == null || note.trim().isEmpty) ? 'Approved.' : note.trim();
    if (request.type == ResponseType.isolateHost) {
      hostById(request.hostId).isolated = true;
    }
    _log(user, 'Approved ${request.id}');
    return true;
  }

  bool reject(ApprovalRequest request, AppUser user, String reason) {
    if (!user.canDecide || !request.isPending) return false;
    request.status = ApprovalStatus.rejected;
    request.decidedBy = user.name;
    request.decidedAt = DateTime.now();
    request.decisionNote = reason.trim();
    _log(user, 'Rejected ${request.id}');
    return true;
  }

  /// Lifts the isolation of a host. Lead only.
  bool releaseHost(MonitoredHost host, AppUser user) {
    if (!user.canDecide || !host.isolated) return false;
    host.isolated = false;
    _log(user, 'Released isolation on ${host.hostname}');
    return true;
  }

  void togglePin(MonitoredHost host, AppUser user) {
    host.pinned = !host.pinned;
    _log(user, '${host.pinned ? 'Pinned' : 'Unpinned'} ${host.hostname}');
  }

  void logSignIn(AppUser user) => _log(user, 'Signed in');

  // ---------------------------------------------------------------- live sync

  /// One live-sync tick (every 8 seconds). Updates the pipeline numbers and
  /// host risk, and brings in the next scripted alert.
  /// Returns a short message when something new arrived, otherwise null.
  String? sync() {
    _syncCount++;
    lastSync = DateTime.now();

    // Pipeline numbers move a little each tick.
    pipeline[1].value =
        '${(1700 + _random.nextInt(260)).toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')} events/s';
    pipeline[2].value = 'Lag ${60 + _random.nextInt(160)} msgs';
    pipeline[3].value = '${380 + _random.nextInt(90)} ms latency';

    // Risk drifts on a few hosts. The database host keeps climbing.
    for (final host in hosts) {
      if (host.isolated) continue;
      if (host.hostname == 'db-core-02') {
        host.addRisk(host.risk + 3);
      } else if (_random.nextInt(6) == 0) {
        host.addRisk(host.risk + _random.nextInt(7) - 3);
      }
    }

    if (_incoming.isNotEmpty) {
      final alert = _incoming.removeAt(0);
      alert.raisedAt = DateTime.now();
      alerts.insert(0, alert);
      final host = hostById(alert.hostId);
      host.addRisk(host.risk + 8);
      return 'New ${alert.severity.label.toLowerCase()} alert ${alert.id} on ${host.hostname}';
    }
    return null;
  }

  int get syncCount => _syncCount;

  // ------------------------------------------------------------- activity log

  List<ActivityEntry> get activity => _activity.reversed.toList();

  void _log(AppUser user, String action) {
    _activity.add(ActivityEntry(user.name, action, DateTime.now()));
  }
}
