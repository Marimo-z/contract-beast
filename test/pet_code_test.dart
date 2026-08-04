import 'package:contract_beast/core/utils/pet_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatPetCode pads to CB-xxx', () {
    expect(formatPetCode(1), 'CB-001');
    expect(formatPetCode(12), 'CB-012');
    expect(formatPetCode(123), 'CB-123');
    expect(formatPetCode(1234), 'CB-1234');
  });
}
