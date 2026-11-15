import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gs_personal_pro/app.dart';

void main() {
  testWidgets('GS Personal Pro inicia no login', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: GSApp()));
    await tester.pumpAndSettle();
    expect(find.text('GS Personal Pro'), findsWidgets);
  });
}
