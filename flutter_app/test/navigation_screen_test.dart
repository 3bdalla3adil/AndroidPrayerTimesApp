import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/services/app_routes.dart';
import '../lib/theme/app_theme.dart';

void main() {
  testWidgets('unknown route shows a recovery action instead of home silently', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CupertinoTheme(
          data: AppTheme.data,
          child: AppRoutes.screenForRoute('/not-a-real-route'),
        ),
      ),
    );

    expect(find.text('الصفحة غير متاحة'), findsOneWidget);
    expect(find.text('/not-a-real-route'), findsOneWidget);
    expect(find.text('العودة إلى الرئيسية'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
