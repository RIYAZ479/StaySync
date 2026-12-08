import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/features/auth/screens/login_screen.dart';
import 'package:staysync_mobile/main.dart';

void main() {
  testWidgets('StaySyncApp launches on LoginScreen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StaySyncApp());

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('StaySync'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
