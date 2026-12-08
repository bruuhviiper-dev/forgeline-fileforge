// FileForge entry point
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/billing/purchase_service.dart';
import 'core/common/app_state.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/file_repository.dart';
import 'data/services/notification_service.dart';
import 'navigation/app_router.dart';
import 'screens/home/file_browser_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  final purchase = PurchaseService();
  await appState.init();
  await purchase.init();
  await NotificationService.instance.init();
  runApp(FileForgeApp(appState: appState, purchase: purchase));
}

class FileForgeApp extends StatelessWidget {
  final AppState appState;
  final PurchaseService purchase;

  const FileForgeApp({super.key, required this.appState, required this.purchase});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: purchase),
        ChangeNotifierProvider(
          create: (_) => FileBrowserState(FileRepository()),
        ),
      ],
      child: Consumer<AppState>(
        builder: (context, state, child) {
          final router = buildRouter(state);
          return MaterialApp.router(
            title: 'FileForge',
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: state.themeMode,
            routerConfig: router,
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
