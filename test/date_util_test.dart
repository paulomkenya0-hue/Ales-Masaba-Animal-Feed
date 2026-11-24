import 'package:flutter_test/flutter_test.dart';
import 'package:ales_masaba_feed/core/utils/date_util.dart';

void main() {
  group('DateUtil - Saa za Tanzania (East Africa Time UTC+3)', () {
    test('Hubadilisha ISO UTC string (Z) kuwa saa za Tanzania (UTC+3)', () {
      // 07:00 UTC = 10:00 Tanzania
      final utcIso = '2026-11-24T07:00:00.000Z';
      final formatted = DateUtil.formatTanzania(utcIso);
      expect(formatted, '24/11/2026 10:00');
    });

    test('Inahifadhi wall-clock time ya Tanzania bila kiambishi cha timezone', () {
      // 10:30 recorded as local wall clock
      final localIso = '2026-11-24T10:30:00.000';
      final formatted = DateUtil.formatTanzania(localIso);
      expect(formatted, '24/11/2026 10:30');
    });

    test('formatTanzaniaDate inatoa muundo wa dd/MM/yyyy', () {
      final utcIso = '2026-11-24T22:00:00.000Z'; // 22:00 UTC = 01:00 kesho yake Tanzania
      final formatted = DateUtil.formatTanzaniaDate(utcIso);
      expect(formatted, '25/11/2026');
    });

    test('formatTanzaniaTime inatoa saa na dakika pekee', () {
      final utcIso = '2026-11-24T06:45:00.000Z'; // 06:45 UTC = 09:45 Tanzania
      final timeStr = DateUtil.formatTanzaniaTime(utcIso);
      expect(timeStr, '09:45');
    });
  });
}
