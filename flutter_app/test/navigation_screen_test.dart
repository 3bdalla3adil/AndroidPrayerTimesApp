import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/screens/more_screen.dart';
import '../lib/services/app_routes.dart';
import '../lib/theme/app_theme.dart';

Widget _testApp(Widget child) {
  return MaterialApp(
    home: CupertinoTheme(
      data: AppTheme.data,
      child: child,
    ),
  );
}

void main() {
  testWidgets('More screen exposes the same core destinations in one list', (tester) async {
    await tester.pumpWidget(_testApp(const MoreScreen()));

    expect(find.text('العلامات المرجعية'), findsOneWidget);
    expect(find.text('الورد اليومي'), findsOneWidget);
    expect(find.text('حفظ القرآن'), findsOneWidget);
    expect(find.text('مواقيت الصلاة'), findsOneWidget);
    expect(find.text('اتجاه القبلة'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
  });

  testWidgets('unknown route shows a recovery action instead of home silently', (tester) async {
    await tester.pumpWidget(_testApp(AppRoutes.screenForRoute('/not-a-real-route')));

    expect(find.text('الصفحة غير متاحة'), findsOneWidget);
    expect(find.text('/not-a-real-route'), findsOneWidget);
    expect(find.text('العودة إلى الرئيسية'), findsOneWidget);
  });
}
