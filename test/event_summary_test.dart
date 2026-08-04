import 'package:contract_beast/core/dicts/app_dicts.dart';
import 'package:contract_beast/data/repositories/event_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EventRepository.buildSummary', () {
    test('feed with amount', () {
      expect(
        EventRepository.buildSummary(EventTypeDict.feed, {
          'food': '老鼠',
          'amount': '1',
          'unit': '只',
        }),
        '老鼠 1只',
      );
    });

    test('weight', () {
      expect(
        EventRepository.buildSummary(EventTypeDict.weight, {
          'value': 120.5,
          'unit': 'g',
        }),
        '120.5g',
      );
    });

    test('observe fallback', () {
      expect(
        EventRepository.buildSummary(EventTypeDict.observe, {}),
        '观察记录',
      );
    });

    test('custom title', () {
      expect(
        EventRepository.buildSummary('custom_1', {'title': '蜕皮'}),
        '蜕皮',
      );
    });
  });
}
