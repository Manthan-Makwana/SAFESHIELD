import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:safeshield/core/l10n/app_localizations.dart';
import 'package:safeshield/core/theme/safeshield_theme.dart';
import 'package:safeshield/data/database/app_database.dart';
import 'package:safeshield/data/native/vpn_bridge.dart';
import 'package:safeshield/presentation/navigation/app_router.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final db = await AppDatabase.open();
  final navigatorKey = GlobalKey<NavigatorState>();
  final router = createSafeShieldRouter(navigatorKey: navigatorKey);

  final bridge = MethodChannelVpnBridge(
    onBlockedSiteOpened: (domain, categoryId) {
      router.go(
        '/blocked?domain=${Uri.encodeComponent(domain)}'
        '&category=${Uri.encodeComponent(categoryId)}',
      );
    },
    onOpenRouteRequested: (route) {
      router.push(route);
    },
  );

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        vpnBridgeProvider.overrideWithValue(bridge),
      ],
      child: SafeShieldApp(router: router),
    ),
  );
}

class SafeShieldApp extends ConsumerWidget {
  const SafeShieldApp({super.key, required this.router});
  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appControllerProvider).settings;
    final reduceMotion = settings.reducedMotion;

    return MaterialApp.router(
      title: 'SafeShield',
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      theme: SafeShieldTheme.light(reduceMotion: reduceMotion),
      darkTheme: SafeShieldTheme.dark(reduceMotion: reduceMotion),
      locale: Locale(settings.languageCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
