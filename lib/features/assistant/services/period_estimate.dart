import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/models/health_data_type.dart';

class PeriodEstimate {
  const PeriodEstimate(this.starts, this.nextStart);

  final List<DateTime> starts;
  final DateTime? nextStart;

  static Future<PeriodEstimate> readFromHealth(DateTime today) async {
    const channel = MethodChannel('app.device_tools');
    final raw = await channel.invokeMethod<String>(
      'getHealthSummary',
      jsonEncode({
        'types': [HealthDataTypeIds.menstrualFlow],
      }),
    );
    final payload = jsonDecode(raw ?? '{}') as Map<String, dynamic>;
    final flow = payload['menstrual_flow'];
    if (flow is! Map || !['ok', 'unavailable'].contains(flow['status'])) {
      throw const FormatException('Health data unavailable');
    }
    final records = flow['records'] as List? ?? const [];
    return fromRecords(records.whereType<Map>(), today);
  }

  static PeriodEstimate fromRecords(
    Iterable<Map<dynamic, dynamic>> records,
    DateTime today,
  ) {
    final current = DateTime.utc(today.year, today.month, today.day);
    final starts = <DateTime>{};
    for (final record in records) {
      if (record['is_cycle_start'] != true || record['flow'] == 'none') {
        continue;
      }
      final start = DateTime.tryParse(record['start']?.toString() ?? '');
      if (start == null) continue;
      final local = start.toLocal();
      final day = DateTime.utc(local.year, local.month, local.day);
      if (!day.isAfter(current)) starts.add(day);
    }
    final sorted = starts.toList()..sort();
    final intervals = <int>[
      for (var i = sorted.length - 1; i > 0 && i >= sorted.length - 3; i--)
        sorted[i].difference(sorted[i - 1]).inDays,
    ]..sort();
    DateTime? next;
    if (intervals.length >= 2 &&
        intervals.first >= 15 &&
        intervals.last <= 60 &&
        intervals.last - intervals.first <= 14) {
      final middle = intervals.length ~/ 2;
      final estimate =
          ((intervals[middle] + intervals[(intervals.length - 1) ~/ 2]) / 2)
              .round();
      final candidate = sorted.last.add(Duration(days: estimate));
      if (!candidate.isBefore(current)) next = _localDay(candidate);
    }
    return PeriodEstimate(sorted.map(_localDay).toList(), next);
  }

  static DateTime _localDay(DateTime day) =>
      DateTime(day.year, day.month, day.day);
}
