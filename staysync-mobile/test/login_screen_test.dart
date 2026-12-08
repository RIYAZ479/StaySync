import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/auth/screens/forgot_password_screen.dart';
import 'package:staysync_mobile/features/auth/screens/login_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_dashboard.dart';
import 'package:staysync_mobile/features/warden/screens/warden_dashboard.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen());
  }

  group('LoginScreen Phase 1 UI & Navigation', () {
    testWidgets('shows validation errors when submitting empty fields', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email or ID'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(find.byType(StudentDashboard), findsNothing);
      expect(find.byType(WardenDashboard), findsNothing);
    });

    testWidgets('validates invalid email and short password', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'bad@email');
      await tester.enterText(fields.at(1), '123');

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
    });

    testWidgets('toggles password visibility on suffix icon tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());

      EditableText passwordEditable() =>
          tester.widgetList<EditableText>(find.byType(EditableText)).last;

      expect(passwordEditable().obscureText, isTrue);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(passwordEditable().obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      expect(passwordEditable().obscureText, isTrue);
    });

    testWidgets('opens ForgotPasswordScreen and validates reset request', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());

      await tester.ensureVisible(find.text('Forgot Password?'));
      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordScreen), findsOneWidget);

      await tester.tap(find.text('Send Reset Instructions'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your email or ID'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'STU1024');
      await tester.tap(find.text('Send Reset Instructions'));
      await tester.pumpAndSettle();

      expect(find.text('Reset Instructions Sent'), findsOneWidget);
    });

    testWidgets('navigates to StudentDashboard when Student logs in', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'STU1024');
      await tester.enterText(fields.at(1), 'demoPass1');

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.byType(StudentDashboard), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('navigates to WardenDashboard when Warden logs in', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestApp());

      await tester.tap(find.text('Warden'));
      await tester.pumpAndSettle();

      expect(find.text('Email or Warden ID'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'warden@staysync.edu');
      await tester.enterText(fields.at(1), 'demoPass1');

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.byType(WardenDashboard), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    });
  });
}
