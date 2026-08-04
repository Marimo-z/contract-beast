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
        '老鼠 · 1只',
      );
    });

    test('feed with amount and mass', () {
      expect(
        EventRepository.buildSummary(EventTypeDict.feed, {
          'food': '鸡胸',
          'amount': '2',
          'unit': '',
          'mass': '50',
          'massUnit': 'g',
        }),
        '鸡胸 · 2 · 50g',
      );
    });

    test('feed with mass only', () {
      expect(
        EventRepository.buildSummary(EventTypeDict.feed, {
          'food': '猫粮',
          'amount': '',
          'mass': '30',
          'massUnit': 'g',
        }),
        '猫粮 · 30g',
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
