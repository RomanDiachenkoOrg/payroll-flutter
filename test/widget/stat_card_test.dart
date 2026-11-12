import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_flutter/data/models/pay_run.dart';
import 'package:payroll_flutter/ui/common/status_chip.dart';
import 'package:payroll_flutter/ui/dashboard/stat_card.dart';

void main() {
  testWidgets('StatCard renders label, value and caption and is tappable',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 200,
          height: 140,
          child: StatCard(
            icon: Icons.people,
            label: 'Headcount',
            value: '22',
            caption: 'Active employees',
            onTap: () => taps++,
          ),
        ),
      ),
    ));

    expect(find.text('Headcount'), findsOneWidget);
    expect(find.text('22'), findsOneWidget);
    expect(find.text('Active employees'), findsOneWidget);

    await tester.tap(find.byType(StatCard));
    expect(taps, 1);
  });

  testWidgets('StatusChip shows pay run status label', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: StatusChip.payRun(PayRunStatus.calculated)),
    ));
    expect(find.text('Calculated'), findsOneWidget);
  });
}
