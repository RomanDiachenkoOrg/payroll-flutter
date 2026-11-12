import 'package:flutter/material.dart';

import '../../data/models/pay_run.dart';
import '../../data/models/timesheet.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});

  factory StatusChip.timesheet(TimesheetStatus status) => StatusChip(
        label: status.label,
        color: switch (status) {
          TimesheetStatus.draft => Colors.blueGrey,
          TimesheetStatus.submitted => Colors.orange,
          TimesheetStatus.approved => Colors.green,
          TimesheetStatus.rejected => Colors.red,
        },
      );

  factory StatusChip.payRun(PayRunStatus status) => StatusChip(
        label: status.label,
        color: switch (status) {
          PayRunStatus.draft => Colors.blueGrey,
          PayRunStatus.calculated => Colors.indigo,
          PayRunStatus.approved => Colors.orange,
          PayRunStatus.paid => Colors.green,
        },
      );

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
