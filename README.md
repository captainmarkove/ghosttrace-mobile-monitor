<div align="center">

<img src="docs/screenshots/07-overview.png" width="190" alt="GhostTrace Mobile Monitor overview" />

# GhostTrace Mobile Monitor

**A security operations console for your pocket.**
Watch a fleet of Linux hosts, triage alerts, and approve response actions from a phone.

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Packages](https://img.shields.io/badge/third--party%20packages-0-1F5FD6)
![Tests](https://img.shields.io/badge/tests-31%20passing-2EA043)
![Analyzer](https://img.shields.io/badge/flutter%20analyze-no%20issues-2EA043)

CSC303 Mobile Application Development, COMSATS University Islamabad

</div>

---

## Overview

GhostTrace Mobile Monitor is the mobile companion of **GhostTrace**, our final year project: a zero-trust runtime defence platform for Linux workloads (eBPF, Falco, Tetragon, Kafka, OpenSearch and three cooperating AI agents).

An analyst who is away from a workstation needs to answer three questions fast: *is something wrong, what is the evidence, and who is allowed to act?* This app answers them on a phone. Dangerous actions such as isolating a production host go through an approval step, so nobody can take a server offline by accident.

The app runs fully offline on built-in demo data that follows the real platform's scenario, so every screen can be demonstrated without a server.

## Features

| Area | What you can do |
| --- | --- |
| **Overview** | Average risk gauge, environment status, open alerts, contained and suspicious hosts, pending approvals, telemetry pipeline health |
| **Alerts** | Filter by severity, hide closed alerts, read evidence (process, user, command line, parent), see detector, MITRE ATT&CK technique and confidence |
| **Triage** | Acknowledge with a validated note, mark false positive, or escalate to the Security Lead |
| **Hosts** | Search by name, IP or role, filter by state, pin hosts, view risk trend and related alerts |
| **Response** | Request actions (isolate host, kill process tree, block outbound traffic), then approve or reject with a reason |
| **Attack emulation** | Red-team runs with the techniques detected and missed, and coverage per run |
| **Live sync** | A timer refreshes the pipeline every 8 seconds and announces new alerts with a SnackBar |
| **Roles** | Security Lead, SOC Analyst and Platform Engineer, each with different permissions |

## Screenshots

All screenshots are taken from the running app.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/02-login-validation.png" width="200"/><br/><sub>Login validation</sub></td>
    <td align="center"><img src="docs/screenshots/07-overview.png" width="200"/><br/><sub>Overview</sub></td>
    <td align="center"><img src="docs/screenshots/10-alerts.png" width="200"/><br/><sub>Alerts</sub></td>
    <td align="center"><img src="docs/screenshots/12-alert-detail.png" width="200"/><br/><sub>Alert detail</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/16-hosts.png" width="200"/><br/><sub>Hosts</sub></td>
    <td align="center"><img src="docs/screenshots/18-host-detail.png" width="200"/><br/><sub>Host detail</sub></td>
    <td align="center"><img src="docs/screenshots/22-response-queue-lead.png" width="200"/><br/><sub>Approval queue</sub></td>
    <td align="center"><img src="docs/screenshots/09-attack-emulation.png" width="200"/><br/><sub>Attack emulation</sub></td>
  </tr>
</table>

More screens are in [`docs/screenshots`](docs/screenshots).

## Roles and permissions

| Capability | Security Lead | SOC Analyst | Platform Engineer |
| --- | :---: | :---: | :---: |
| View alerts, hosts, coverage | Yes | Yes | Yes |
| Acknowledge, close, escalate alerts | Yes | Yes | No |
| Request a response action | Yes | Yes | No |
| Approve or reject a request | Yes | No | No |
| Release an isolated host | Yes | No | No |

Permissions are enforced inside the service layer as well as in the UI, so a screen can never bypass them.

## Demo accounts

| Role | Email | Password |
| --- | --- | --- |
| Security Lead | `jamshaid@ghosttrace.local` | `lead123` |
| SOC Analyst | `faizan@ghosttrace.local` | `analyst123` |
| Platform Engineer | `engineer@ghosttrace.local` | `engineer123` |

On the login screen, tap an account to fill in the form. After about 8 seconds the first new alert arrives.

## Getting started

Requirements: Flutter 3.x with Dart 3.x.

```bash
flutter pub get
flutter run -d chrome      # or an emulator or a connected phone
```

```bash
flutter analyze            # no issues
flutter test               # 31 tests
```

Tip: in Chrome press F12 and use device mode at about 390 x 844 to see the phone layout.

## How it works

```
Splash ──► Login ──► Home (NavigationBar, 5 tabs)
              │          ├─ Overview ──► Host detail / Attack emulation
              └─► Register   ├─ Alerts   ──► Alert detail ──► Host detail
                             ├─ Hosts    ──► Host detail ──► Request sheet
                             ├─ Response ──► Approve / Reject / New request
                             └─ Profile  ──► Sign out
```

Screens only draw the interface. Every action calls a service that changes the data, and `setState` redraws. A `Timer.periodic` on the home screen calls `MonitorService.sync()` to move risk scores, update the pipeline numbers and release the next scripted alert.

## Project structure

```
lib/
├── main.dart                   Entry point, theme, named routes
├── models/models.dart          Enums and classes, plus rules such as host state
├── data/demo_data.dart         24 hosts, 12 alerts, 6 requests, 4 emulation runs
├── services/
│   ├── auth_service.dart       Login, register, validators
│   └── monitor_service.dart    Triage, approvals, search, filters, live sync
├── theme/app_theme.dart        Colours, fonts, dark Material 3 theme
├── widgets/
│   ├── common_widgets.dart     Reusable stateless widgets
│   └── dialogs.dart            Confirm, text prompt, request bottom sheet
└── screens/                    Splash, login, register, home and the tabs, detail screens
test/
├── logic_test.dart             24 unit tests
└── widget_test.dart            7 widget tests
```

## Course concepts used

- Dart logic: enums, classes, getters, collections
- StatelessWidget and StatefulWidget with `setState`
- Forms with `GlobalKey<FormState>` and validators
- Authentication and role based permissions
- Navigation with named routes and `Navigator.push`
- Dialogs, bottom sheets and SnackBars
- `Timer.periodic` for live updates
- No third-party packages

## Design

Dark theme with one blue accent and thin borders. Colour carries meaning only: severity for alerts, state for hosts. Hostnames, ids and command lines use JetBrains Mono, everything else uses Inter. Both fonts are bundled.

## Limitations and next steps

- Data is a built-in demo dataset. The services are the only code that touches data, so they can be replaced with calls to the real GhostTrace API.
- Accounts and actions live in memory and reset when the app restarts.
- Push notifications for critical alerts and a longer risk history need the real backend.

## Authors

| Name | Registration No |
| --- | --- |
| Jamshaid Fareed | FA23-BCT-014 |
| Faizan Ikram | FA23-BCT-010 |

Course: CSC303 Mobile Application Development, instructor Sara Ali.
COMSATS University Islamabad, Islamabad Campus.
