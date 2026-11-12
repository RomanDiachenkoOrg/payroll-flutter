# Acme Payroll (Flutter)

A payroll & HR mobile app for a small company. Admins manage employees,
departments, pay runs and tax settings; managers review their team's
timesheets and payroll cost reports; employees log their weekly hours and
read their own payslips. Everything runs on-device against a local SQLite
database that is created and filled with demo data the first time the app
starts - no backend required.

Primary target is Android; the code is plain Flutter and also runs on iOS.

## Tech stack

- Flutter 3.24 / Dart 3.5
- [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) for state management
- [go_router](https://pub.dev/packages/go_router) with a role-aware bottom navigation shell
- [sqflite](https://pub.dev/packages/sqflite) local database with a small repository layer
- Material 3 theming (light / dark)
- `flutter_test` + [sqflite_common_ffi](https://pub.dev/packages/sqflite_common_ffi) for tests

## Prerequisites

| Tool | Version |
| --- | --- |
| Flutter SDK | 3.24.x (stable) |
| Dart | 3.5.x (bundled with Flutter) |
| Android SDK | API 34, build-tools 34 |
| JDK | 17 |
| An Android emulator or device | Android 5.0 (API 21)+ |

Run `flutter doctor` to check your setup.

## How to run

```bash
git clone https://github.com/RomanDiachenkoOrg/payroll-flutter.git
cd payroll-flutter
flutter pub get
flutter run            # picks the running emulator / connected device
```

Build an installable debug APK:

```bash
flutter build apk --debug
# -> build/app/outputs/flutter-apk/app-debug.apk
```

CI builds the same APK on every push; download it from the
`payroll-flutter-debug-apk` artifact of the latest workflow run.

The database (`payroll.db`) is created in the app's databases directory on
first launch and seeded with demo data. To start fresh, clear the app's
storage or uninstall it.

## Demo accounts

All demo users share the password `Passw0rd!`. The login screen also has
one-tap shortcuts that fill in the credentials.

| Email | Role | Can do |
| --- | --- | --- |
| `admin@acme.test` | Admin | Everything: employees, departments, pay runs, reports, tax settings, users, audit log |
| `manager@acme.test` | Manager (Engineering) | Dashboard, browse employees, approve / reject Engineering timesheets, reports |
| `employee@acme.test` | Employee (Emily Carter) | Own profile, own payslips, log and submit own timesheets |

Seed data: 5 departments, 25 employees (salaried and hourly, 3 inactive),
salary history, timesheets in every status, two paid pay runs for the past
two months and a draft pay run for the current month.

## Screens / routes

| Route | Screen | Roles |
| --- | --- | --- |
| `/login` | Sign in with validation and demo account shortcuts | all |
| `/dashboard` | Headcount, last payroll, pending timesheets, next pay date, payroll chart | admin, manager |
| `/me` | My profile with salary history and payslips | employee |
| `/employees` | Search, filter by department/status, sort, paging | admin, manager |
| `/employees/new`, `/employees/:id/edit` | Employee form (required fields, email format, unique email, salary > 0, hire date) | admin |
| `/employees/:id` | Employee detail, salary history, add raise, payslips, deactivate | admin, manager |
| `/timesheets` | Timesheet list with status filter | all (scoped by role) |
| `/timesheets/new`, `/timesheets/:id` | Weekly timesheet (7 days, 0-24h), submit, approve / reject with reason | all |
| `/payruns` | Pay run list, create pay run for a month | admin |
| `/payruns/:id` | Calculate, review lines, approve, mark paid, CSV export | admin |
| `/payslips/:id` | Payslip breakdown, print-friendly view, CSV export | owner, admin, manager |
| `/my-payslips` | Own payslips | employee |
| `/reports` | Payroll cost by department for a period, CSV export | admin, manager |
| `/departments` | Department CRUD | admin |
| `/settings/tax` | Tax brackets & contribution rates, deduction types | admin |
| `/users` | User accounts and last sign-in | admin |
| `/audit` | Audit log with action / text filter | admin |
| `/more` | Secondary navigation and sign out | all |

### Payroll rules

- Salaried: gross = annual salary / 12
- Hourly: gross = rate x regular hours + rate x 1.5 x overtime hours, where
  overtime is anything above 40 hours in a week (approved timesheets only)
- Income tax on monthly gross: 0% up to $1,000, 15% up to $4,000, 25% above
- Social contribution 5% of gross; pension 3% of gross when opted in
- Other fixed deductions per employee (health insurance, union dues...)
- Net = gross - tax - social - pension - other, rounded half-up to cents (USD)

Pay runs move through Draft -> Calculated -> Approved -> Paid.

## Project structure

```
lib/
  main.dart                 app entry point, opens the database
  app.dart                  MaterialApp.router + theme
  core/                     money/date helpers, validators, CSV writer, theme
  data/
    db/                     schema, database bootstrap, demo seed
    models/                 plain Dart entities
    repositories/           SQL access per aggregate
  domain/                   payroll calculator, password hashing, CSV exports
  router/                   go_router config and role-based route guard
  state/                    Riverpod providers and controllers
  ui/                       screens grouped by feature + shared widgets
test/                       unit, repository (sqflite ffi) and widget tests
android/                    Android host project (com.acme.payroll.flutter)
```

## Running the tests

```bash
flutter test
```

Repository tests run against an in-memory SQLite database through
`sqflite_common_ffi`. On Linux this needs the system SQLite library
(`sudo apt-get install libsqlite3-dev`), macOS ships with it, and on Windows
`sqlite3.dll` must be on the `PATH`.

Static analysis:

```bash
flutter analyze
```
