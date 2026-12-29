import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aap/main.dart';
import 'package:aap/screens/login_screen.dart';

void main() {
  testWidgets('SplashScreen renders tagline and transitions to LoginScreen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BhujEnterprisesApp());
    expect(find.text('Better Healthcare'), findsOneWidget);
    expect(find.text('Brighter Tomorrow'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Doctor Login'), findsOneWidget);
  });

  testWidgets('LoginScreen renders all form fields and buttons', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Doctor Login'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Please login to continue'), findsOneWidget);
    expect(find.text('Email or Mobile Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.textContaining('BHUJ ENTERPRISES'), findsOneWidget);
  });
}
