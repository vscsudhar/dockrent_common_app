import 'package:dockrent_app/app/app.bottomsheets.dart';
import 'package:dockrent_app/app/app.dialogs.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();
  await locator<ThemeService>().init();
  setupDialogUi();
  setupBottomSheetUi();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeService = locator<ThemeService>();

    return ListenableBuilder(
      listenable: themeService,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildTheme(
            Brightness.light,
            seedColor: themeService.primaryColor,
            secondaryColor: themeService.secondaryColor,
            radius: themeService.borderRadius,
          ),
          darkTheme: AppTheme.buildTheme(
            Brightness.dark,
            seedColor: themeService.primaryColor,
            secondaryColor: themeService.secondaryColor,
            radius: themeService.borderRadius,
          ),
          themeMode: themeService.themeMode,
          initialRoute: Routes.startupView,
          onGenerateRoute: StackedRouter().onGenerateRoute,
          navigatorKey: StackedService.navigatorKey,
          navigatorObservers: [StackedService.routeObserver],
        );
      },
    );
  }
}
