import 'package:flutter_test/flutter_test.dart';

import 'package:Kelivo/core/models/assistant.dart';
import 'package:Kelivo/features/home/utils/callhome_entry_uri.dart';

void main() {
  test('Callhome link carries the current Nianlun window in its fragment', () {
    const assistant = Assistant(
      id: 'assistant',
      name: 'Puppi',
      nianlunEnabled: true,
      nianlunBaseUrl: 'https://resumed.wang/nianlun-test/',
      nianlunToken: 'private-token',
      nianlunWindowId: 'window-1',
    );

    final uri = callhomeEntryUri(assistant)!;

    expect(uri.path, '/nianlun-test/callhome/');
    expect(uri.query, isEmpty);
    expect(Uri.splitQueryString(uri.fragment), {
      'window_id': 'window-1',
      'token': 'private-token',
    });
  });

  test('Callhome link is unavailable until Nianlun is configured', () {
    const assistant = Assistant(id: 'assistant', name: 'Puppi');

    expect(callhomeEntryUri(assistant), isNull);
  });
}
