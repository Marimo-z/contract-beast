import 'package:contract_beast/services/app_update_checker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizeVersion strips v prefix and build meta', () {
    expect(AppUpdateChecker.normalizeVersion('v1.6.0'), '1.6.0');
    expect(AppUpdateChecker.normalizeVersion('1.6.0+12'), '1.6.0');
  });

  test('compareSemver detects newer remote release', () {
    expect(AppUpdateChecker.compareSemver('1.6.0', '1.5.0'), greaterThan(0));
    expect(AppUpdateChecker.compareSemver('1.6.0', '1.6.0'), 0);
    expect(AppUpdateChecker.compareSemver('1.5.9', '1.6.0'), lessThan(0));
    expect(AppUpdateChecker.isRemoteNewer('1.6.0', 'v1.7.0'), isTrue);
    expect(AppUpdateChecker.isRemoteNewer('1.6.0', 'v1.6.0'), isFalse);
  });
}
