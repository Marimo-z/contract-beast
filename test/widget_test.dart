import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:contract_beast/app/app.dart';

void main() {
  testWidgets('App boots with ProviderScope', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ContractBeastApp()));
    await tester.pump();
    expect(find.textContaining('档案'), findsWidgets);
  });
}
