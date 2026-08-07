import 'package:contract_beast/core/event_icons/event_icon_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sanitize uses spray_can instead of cleaning mop', () {
    expect(
      EventIconCatalog.resolve(icon: 'cleaning_services', code: 'snake_sanitize'),
      'spray_can',
    );
    expect(
      EventIconCatalog.resolve(icon: 'cleaning_services', code: 'gecko_sanitize'),
      'spray_can',
    );
  });

  test('legacy material names map into catalog', () {
    expect(EventIconCatalog.resolve(icon: 'restaurant'), 'utensils');
    expect(EventIconCatalog.resolve(icon: 'water_drop'), 'droplet');
    expect(EventIconCatalog.resolve(icon: 'edit_note'), 'clipboard_pen');
  });

  test('explicit catalog id wins over code override', () {
    expect(
      EventIconCatalog.resolve(icon: 'paw_print', code: 'snake_sanitize'),
      'paw_print',
    );
  });

  test('asset paths exist for every catalog icon', () async {
    for (final icon in EventIconCatalog.icons) {
      final path = EventIconCatalog.assetPath(icon.id);
      expect(path, 'assets/event_icons/${icon.id}.svg');
    }
    expect(EventIconCatalog.icons.length, 36);
  });
}
