import 'package:audiobook_app/core/utils/duration_format.dart';
import 'package:audiobook_app/core/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DurationFormat', () {
    test('clock shows minutes and seconds', () {
      expect(const Duration(minutes: 4, seconds: 5).clock, '4:05');
    });

    test('clock adds hours when needed', () {
      expect(const Duration(hours: 1, minutes: 2, seconds: 9).clock, '1:02:09');
    });

    test('humanized rounds to readable units', () {
      expect(const Duration(seconds: 30).humanized, '30 sec');
      expect(const Duration(minutes: 45).humanized, '45 min');
      expect(const Duration(hours: 2, minutes: 10).humanized, '2 h 10 min');
      expect(const Duration(hours: 3).humanized, '3 h');
    });
  });

  group('ByteFormat', () {
    test('formats bytes, kilobytes and megabytes', () {
      expect(512.bytesLabel, '512 B');
      expect(2048.bytesLabel, '2 KB');
      expect((24.6 * 1024 * 1024).round().bytesLabel, '24.6 MB');
    });
  });

  testWidgets('MessageView.error shows a retry button that works', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessageView.error(message: 'Offline', onAction: () => retried = true),
        ),
      ),
    );

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });
}
