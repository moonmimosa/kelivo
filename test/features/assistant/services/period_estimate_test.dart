import 'package:Kelivo/features/assistant/services/period_estimate.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _sample(int month, int day, {String flow = 'light'}) => {
  'start': DateTime(2026, month, day, 12).toUtc().toIso8601String(),
  'is_cycle_start': true,
  'flow': flow,
};

void main() {
  test('deduplicates cycle starts and ignores no-flow records', () {
    final estimate = PeriodEstimate.fromRecords([
      _sample(8, 29),
      _sample(9, 27),
      _sample(9, 27),
      _sample(10, 25),
      _sample(11, 1, flow: 'none'),
    ], DateTime(2026, 11, 3));

    expect(estimate.starts, hasLength(3));
    expect(estimate.nextStart, DateTime(2026, 11, 23));
  });

  test('does not extrapolate a date from missing or outdated records', () {
    final records = [_sample(8, 29), _sample(9, 27), _sample(10, 25)];
    expect(
      PeriodEstimate.fromRecords(
        records.take(2),
        DateTime(2026, 10, 1),
      ).nextStart,
      isNull,
    );
    expect(
      PeriodEstimate.fromRecords(records, DateTime(2026, 11, 29)).nextStart,
      isNull,
    );
  });
}
