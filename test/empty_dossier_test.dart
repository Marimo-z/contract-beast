import 'package:contract_beast/app/theme/app_colors.dart';
import 'package:contract_beast/shared/widgets/empty_dossier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EmptyDossier shows message and action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: const [AppColors.light],
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F5D50)),
        ),
        home: Scaffold(
          body: EmptyDossier(
            message: '尚无档案',
            actionLabel: '创建第一只宠物',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('尚无档案'), findsOneWidget);
    expect(find.text('创建第一只宠物'), findsOneWidget);
    expect(find.text('EMPTY DOSSIER'), findsOneWidget);

    await tester.tap(find.text('创建第一只宠物'));
    await tester.pump();
    expect(tapped, isTrue);
  });
}
