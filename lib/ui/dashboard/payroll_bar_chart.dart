import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../data/models/pay_run.dart';

/// Lightweight bar chart of gross payroll per pay run.
class PayrollBarChart extends StatelessWidget {
  const PayrollBarChart({super.key, required this.runs, this.height = 160});

  final List<PayRun> runs;
  final double height;

  static final _label = DateFormat('MMM');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (runs.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('No pay runs yet')),
      );
    }
    final maxValue = runs.map((r) => r.totalGross).fold<double>(0, math.max);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final run in runs)
            Expanded(
              child: Tooltip(
                message: formatUsd(run.totalGross),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        run.totalGross == 0
                            ? '-'
                            : '${(run.totalGross / 1000).toStringAsFixed(0)}k',
                        style: theme.textTheme.labelSmall,
                      ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: maxValue == 0
                            ? 2
                            : math.max(2, (height - 44) * run.totalGross / maxValue),
                        decoration: BoxDecoration(
                          color: run.status == PayRunStatus.paid
                              ? theme.colorScheme.primary
                              : theme.colorScheme.primary.withOpacity(0.35),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(_label.format(run.periodStart),
                          style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
