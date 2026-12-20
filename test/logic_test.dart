// Unit tests for the Dart logic: models, validators, services and rules.

import 'package:flutter_test/flutter_test.dart';
import 'package:ghosttrace_mobile/models/models.dart';
import 'package:ghosttrace_mobile/services/auth_service.dart';
import 'package:ghosttrace_mobile/services/monitor_service.dart';

void main() {
  final service = MonitorService.instance;
  late AppUser lead;
  late AppUser analyst;
  late AppUser engineer;

  setUp(() {
    service.reset();
    final users = AuthService.instance.demoUsers;
    lead = users[0];
    analyst = users[1];
    engineer = users[2];
  });

  group('Validators', () {
    test('name needs at least 3 characters', () {
      expect(AuthService.validateName(''), isNotNull);
      expect(AuthService.validateName('Al'), isNotNull);
      expect(AuthService.validateName('Ali'), isNull);
    });

    test('email format', () {
      expect(AuthService.validateEmail(''), isNotNull);
      expect(AuthService.validateEmail('no-at-sign'), isNotNull);
      expect(AuthService.validateEmail('jamshaid@ghosttrace.local'), isNull);
    });

    test('password length and confirmation', () {
      expect(AuthService.validatePassword('12345'), isNotNull);
      expect(AuthService.validatePassword('lead123'), isNull);
      expect(
          AuthService.validateConfirm('abc', 'abd'), 'Passwords do not match');
      expect(AuthService.validateConfirm('abc123', 'abc123'), isNull);
    });

    test('note and reason text', () {
      expect(AuthService.validateText('  ', label: 'Reason'),
          'Reason is required');
      expect(
          AuthService.validateText('abc', min: 10, label: 'Reason'), isNotNull);
      expect(AuthService.validateText('long enough text', min: 10), isNull);
    });
  });

  group('Authentication', () {
    test('valid login returns null and sets the user', () async {
      final error = await AuthService.instance
          .login('Jamshaid@GhostTrace.local ', 'lead123');
      expect(error, isNull);
      expect(AuthService.instance.currentUser?.role, UserRole.securityLead);
    });

    test('wrong password gives an error', () async {
      final error =
          await AuthService.instance.login('jamshaid@ghosttrace.local', 'nope');
      expect(error, 'Incorrect email or password.');
    });

    test('register rejects a duplicate email, accepts a new one', () async {
      final duplicate = await AuthService.instance.register(
          name: 'X Y Z',
          email: 'faizan@ghosttrace.local',
          password: 'abc123',
          role: UserRole.socAnalyst);
      expect(duplicate, isNotNull);
      final created = await AuthService.instance.register(
          name: 'New User',
          email: 'new.user@ghosttrace.local',
          password: 'abc123',
          role: UserRole.socAnalyst);
      expect(created, isNull);
    });
  });

  group('Role permissions', () {
    test('only the lead can decide', () {
      expect(lead.canDecide, isTrue);
      expect(analyst.canDecide, isFalse);
      expect(engineer.canDecide, isFalse);
    });

    test('engineer is read-only', () {
      expect(engineer.canTriage, isFalse);
      expect(analyst.canTriage, isTrue);
    });

    test('initials', () {
      expect(lead.initials, 'JF');
    });
  });

  group('Host rules', () {
    test('state follows risk and isolation', () {
      final host = MonitoredHost(
        id: 'h',
        hostname: 'h',
        role: 'r',
        os: 'o',
        ip: '1.1.1.1',
        riskHistory: [10, 20, 30],
      );
      expect(host.state, HostState.healthy);
      host.addRisk(50);
      expect(host.state, HostState.suspicious);
      host.isolated = true;
      expect(host.state, HostState.contained);
    });

    test('risk is clamped and history keeps 8 samples', () {
      final host = MonitoredHost(
        id: 'h',
        hostname: 'h',
        role: 'r',
        os: 'o',
        ip: '1.1.1.1',
        riskHistory: List.filled(8, 10),
      );
      host.addRisk(250);
      expect(host.risk, 100);
      expect(host.riskHistory.length, 8);
    });

    test('search sorts by risk and filters', () {
      final all = service.searchHosts();
      expect(all.length, 24);
      for (var i = 0; i < all.length - 1; i++) {
        expect(all[i].risk >= all[i + 1].risk, isTrue);
      }
      final k8s = service.searchHosts(query: 'K8S');
      expect(k8s.every((h) => h.hostname.contains('k8s')), isTrue);
      final contained = service.searchHosts(state: HostState.contained);
      expect(contained.every((h) => h.isolated), isTrue);
    });
  });

  group('Alert workflow', () {
    test('filter by severity and open only', () {
      final critical = service.filterAlerts(severity: Severity.critical);
      expect(critical.every((a) => a.severity == Severity.critical), isTrue);
      final open = service.filterAlerts(openOnly: true);
      expect(open.every((a) => a.isOpen), isTrue);
    });

    test('acknowledge stores the note and closes it from the open list', () {
      final alert = service.filterAlerts(openOnly: true).first;
      final before = service.openAlertCount;
      service.acknowledgeAlert(alert, '  checked process tree ', analyst);
      expect(alert.status, AlertStatus.acknowledged);
      expect(alert.note, 'checked process tree');
      expect(service.openAlertCount, before - 1);
    });

    test('escalate creates a pending isolate request', () {
      final alert = service.filterAlerts(openOnly: true).first;
      final pending = service.pendingApprovalCount;
      final request = service.escalateAlert(alert, analyst);
      expect(alert.status, AlertStatus.escalated);
      expect(request.type, ResponseType.isolateHost);
      expect(request.isPending, isTrue);
      expect(service.pendingApprovalCount, pending + 1);
    });
  });

  group('Approvals', () {
    test('analyst cannot approve', () {
      final request = service.approvals.firstWhere((r) => r.isPending);
      expect(service.approve(request, analyst), isFalse);
      expect(request.isPending, isTrue);
    });

    test('lead approving an isolate request contains the host', () {
      final request = service.approvals
          .firstWhere((r) => r.isPending && r.type == ResponseType.isolateHost);
      final host = service.hostById(request.hostId);
      expect(host.isolated, isFalse);
      expect(service.approve(request, lead, note: 'Confirmed'), isTrue);
      expect(request.status, ApprovalStatus.approved);
      expect(request.decisionNote, 'Confirmed');
      expect(host.state, HostState.contained);
    });

    test('rejecting keeps the host online and stores the reason', () {
      final request = service.approvals
          .firstWhere((r) => r.isPending && r.type == ResponseType.isolateHost);
      final host = service.hostById(request.hostId);
      expect(service.reject(request, lead, 'Business hours'), isTrue);
      expect(host.isolated, isFalse);
      expect(request.decisionNote, 'Business hours');
    });

    test('a decided request cannot be decided again', () {
      final request = service.approvals.firstWhere((r) => r.isPending);
      service.reject(request, lead, 'No');
      expect(service.approve(request, lead), isFalse);
    });

    test('release isolation is lead only', () {
      final host = service.hosts.firstWhere((h) => h.isolated);
      expect(service.releaseHost(host, analyst), isFalse);
      expect(service.releaseHost(host, lead), isTrue);
      expect(host.isolated, isFalse);
    });
  });

  group('Live sync and coverage', () {
    test('sync brings in the scripted alerts one by one', () {
      final before = service.alerts.length;
      final message = service.sync();
      expect(message, contains('GT-2048'));
      expect(service.alerts.length, before + 1);
      service.sync();
      service.sync();
      expect(service.sync(), isNull);
      expect(service.syncCount, 4);
    });

    test('coverage is detected divided by total', () {
      final run = service.emulationRuns.first;
      expect(run.coverage, run.detectedCount / run.techniques.length);
      expect(service.overallCoverage, inInclusiveRange(0.0, 1.0));
    });

    test('activity log records actions newest first', () {
      service.logSignIn(lead);
      service.togglePin(service.hosts.first, lead);
      expect(service.activity.first.action, contains('Pinned'));
      expect(service.activity.length, 2);
    });
  });
}
