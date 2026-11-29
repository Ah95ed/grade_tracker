import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:grade_tracker/core/localization/app_localizations.dart';
import 'package:grade_tracker/controllers/auth_controller.dart';
import 'package:grade_tracker/controllers/locale_controller.dart';
import 'package:grade_tracker/controllers/monthly_sheet_controller.dart';
import 'package:grade_tracker/controllers/teacher_personal_controller.dart';
import 'package:grade_tracker/controllers/teacher_profile_controller.dart';
import 'package:grade_tracker/services/storage_service.dart';
import 'package:grade_tracker/views/exam_builder/exam_builder_view.dart';
import 'package:grade_tracker/views/home/widgets/home_drawer_menu.dart';
import 'package:grade_tracker/views/home/widgets/teacher_quick_actions_fab.dart';
import 'package:grade_tracker/views/teacher_personal/teacher_personal_workspace_dialog.dart';

void main() {
  late StorageService storage;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_locale': 'ar'});
    prefs = await SharedPreferences.getInstance();
    storage = await StorageService.init();
    await prefs.setString('app_locale', 'ar');
  });

  Widget createTestWidget({required Widget child}) {
    final sheetCtrl = MonthlySheetController(storage);
    final profileCtrl = TeacherProfileController(storage);
    final personalCtrl = TeacherPersonalController(prefs, userUid: 'test_u');
    final authCtrl = AuthController(storage);
    final localeCtrl = LocaleController(storage);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: sheetCtrl),
        ChangeNotifierProvider.value(value: profileCtrl),
        ChangeNotifierProvider.value(value: personalCtrl),
        ChangeNotifierProvider.value(value: authCtrl),
        ChangeNotifierProvider.value(value: localeCtrl),
      ],
      child: ScreenUtilInit(
        designSize: const Size(1024, 768),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: child,
          ),
        ),
      ),
    );
  }

  group('TeacherQuickActionsFab Tests', () {
    testWidgets('Renders FAB initially closed with tooltip', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          child: const Scaffold(
            floatingActionButton: TeacherQuickActionsFab(),
            body: Center(child: Text('Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TeacherQuickActionsFab), findsOneWidget);
      expect(find.byTooltip('أدوات المعلم السريعة'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
      // Not open yet
      expect(find.text('إنشاء أسئلة'), findsNothing);
      expect(find.text('تنبيهات المعلم'), findsNothing);
      expect(find.text('الجدول الأسبوعي للدروس'), findsNothing);
      expect(find.text('ملاحظات المعلم'), findsNothing);
    });

    testWidgets('Tapping FAB expands all 4 requested options', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          child: const Scaffold(
            floatingActionButton: TeacherQuickActionsFab(),
            body: Center(child: Text('Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap FAB
      await tester.tap(find.byType(TeacherQuickActionsFab));
      await tester.pumpAndSettle();

      // All 4 options must be visible and properly labeled
      expect(find.text('إنشاء أسئلة'), findsOneWidget);
      expect(find.text('تنبيهات المعلم'), findsOneWidget);
      expect(find.text('الجدول الأسبوعي للدروس'), findsOneWidget);
      expect(find.text('ملاحظات المعلم'), findsOneWidget);

      // Icons
      expect(find.byIcon(Icons.quiz_rounded), findsOneWidget);
      expect(find.byIcon(Icons.notifications_active_rounded), findsOneWidget);
      expect(find.byIcon(Icons.calendar_month_rounded), findsOneWidget);
      expect(find.byIcon(Icons.edit_note_rounded), findsOneWidget);
    });

    testWidgets('Tapping backdrop barrier closes speed dial', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          child: const Scaffold(
            floatingActionButton: TeacherQuickActionsFab(),
            body: Center(child: Text('Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open
      await tester.tap(find.byType(TeacherQuickActionsFab));
      await tester.pumpAndSettle();
      expect(find.text('إنشاء أسئلة'), findsOneWidget);

      // Tap outside near top left
      await tester.tapAt(const Offset(50, 50));
      await tester.pumpAndSettle();

      // Closed
      expect(find.text('إنشاء أسئلة'), findsNothing);
      expect(find.text('تنبيهات المعلم'), findsNothing);
    });

    testWidgets('Tapping إنشاء أسئلة navigates to ExamBuilderView', (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        createTestWidget(
          child: const Scaffold(
            floatingActionButton: TeacherQuickActionsFab(),
            body: Center(child: Text('Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open
      await tester.tap(find.byType(TeacherQuickActionsFab));
      await tester.pumpAndSettle();

      // Tap 'إنشاء أسئلة'
      await tester.tap(find.text('إنشاء أسئلة'));
      await tester.pumpAndSettle();

      // ExamBuilderView should be pushed
      expect(find.byType(ExamBuilderView), findsOneWidget);
    });

    testWidgets('Tapping تنبيهات المعلم opens dialog on tab 2', (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        createTestWidget(
          child: const Scaffold(
            floatingActionButton: TeacherQuickActionsFab(),
            body: Center(child: Text('Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open
      await tester.tap(find.byType(TeacherQuickActionsFab));
      await tester.pumpAndSettle();

      // Tap 'تنبيهات المعلم'
      await tester.tap(find.text('تنبيهات المعلم'));
      await tester.pumpAndSettle();

      // Dialog opens
      expect(find.byType(TeacherPersonalWorkspaceDialog), findsOneWidget);
      expect(find.text('المساحة الشخصية للمعلم'), findsOneWidget);
    });

    testWidgets('HomeDrawerMenu has removed items as requested', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          child: const Scaffold(
            body: HomeDrawerMenu(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify removed from bottom sheet as requested by user
      expect(find.text('كتابة وبناء الأسئلة الامتحانية (A4 وزاري)'), findsNothing);
      expect(find.text('المساحة الشخصية للمعلم'), findsNothing);
      expect(find.text('كروت وبطاقات نتائج الفصل'), findsNothing);

      // But batch import remains under data section
      expect(find.text('الاستيراد الدفعي للطلاب (Excel / CSV)'), findsOneWidget);
    });
  });
}
