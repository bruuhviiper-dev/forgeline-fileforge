// FileForge entry point
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/billing/purchase_service.dart';
import 'core/common/app_state.dart';
import 'core/theme/app_theme.dart';
import 'navigation/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  final purchase = PurchaseService();
  await appState.init();
  await purchase.init();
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
