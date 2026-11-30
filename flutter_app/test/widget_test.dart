import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:slotza_mobile/main.dart';
import 'package:slotza_mobile/services/auth_provider.dart';

void main() {
  testWidgets('SlotzaApp renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const SlotzaApp(),
      ),
    );
    expect(find.byType(SlotzaApp), findsOneWidget);
  });
}
