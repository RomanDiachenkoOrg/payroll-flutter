import 'package:sqflite/sqflite.dart';

const _statements = <String>[
  '''
  CREATE TABLE departments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    code TEXT NOT NULL UNIQUE,
    cost_center TEXT NOT NULL DEFAULT ''
  )
  ''',
  '''
  CREATE TABLE employees (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    department_id INTEGER NOT NULL REFERENCES departments(id),
    job_title TEXT NOT NULL,
    pay_type TEXT NOT NULL CHECK (pay_type IN ('salaried', 'hourly')),
    annual_salary REAL NOT NULL DEFAULT 0,
    hourly_rate REAL NOT NULL DEFAULT 0,
    hire_date TEXT NOT NULL,
    active INTEGER NOT NULL DEFAULT 1,
    pension_opt_in INTEGER NOT NULL DEFAULT 0,
    other_deductions REAL NOT NULL DEFAULT 0
  )
  ''',
  'CREATE INDEX idx_employees_department ON employees(department_id)',
  '''
  CREATE TABLE salary_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    employee_id INTEGER NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    effective_date TEXT NOT NULL,
    amount REAL NOT NULL,
    reason TEXT NOT NULL
  )
  ''',
  '''
  CREATE TABLE deduction_types (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    default_amount REAL NOT NULL
  )
  ''',
  '''
  CREATE TABLE timesheets (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    employee_id INTEGER NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    week_start TEXT NOT NULL,
    d0 REAL NOT NULL DEFAULT 0,
    d1 REAL NOT NULL DEFAULT 0,
    d2 REAL NOT NULL DEFAULT 0,
    d3 REAL NOT NULL DEFAULT 0,
    d4 REAL NOT NULL DEFAULT 0,
    d5 REAL NOT NULL DEFAULT 0,
    d6 REAL NOT NULL DEFAULT 0,
    status TEXT NOT NULL,
    rejection_reason TEXT,
    submitted_at TEXT,
    UNIQUE (employee_id, week_start)
  )
  ''',
  '''
  CREATE TABLE pay_runs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    period_start TEXT NOT NULL,
    period_end TEXT NOT NULL,
    pay_date TEXT NOT NULL,
    status TEXT NOT NULL,
    created_at TEXT NOT NULL
  )
  ''',
  '''
  CREATE TABLE payslips (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    pay_run_id INTEGER NOT NULL REFERENCES pay_runs(id) ON DELETE CASCADE,
    employee_id INTEGER NOT NULL REFERENCES employees(id),
    gross REAL NOT NULL,
    regular_hours REAL NOT NULL DEFAULT 0,
    overtime_hours REAL NOT NULL DEFAULT 0,
    income_tax REAL NOT NULL,
    social REAL NOT NULL,
    pension REAL NOT NULL,
    other_deductions REAL NOT NULL,
    net REAL NOT NULL,
    UNIQUE (pay_run_id, employee_id)
  )
  ''',
  '''
  CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    email TEXT NOT NULL UNIQUE,
    display_name TEXT NOT NULL,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL,
    employee_id INTEGER REFERENCES employees(id),
    department_id INTEGER REFERENCES departments(id),
    last_login_at TEXT
  )
  ''',
  '''
  CREATE TABLE audit_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    timestamp TEXT NOT NULL,
    user_email TEXT NOT NULL,
    action TEXT NOT NULL,
    entity TEXT NOT NULL,
    entity_id INTEGER,
    details TEXT NOT NULL DEFAULT ''
  )
  ''',
  '''
  CREATE TABLE settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
  )
  ''',
];

Future<void> createSchema(DatabaseExecutor db) async {
  for (final sql in _statements) {
    await db.execute(sql);
  }
}
