import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'presentation/catalog_screen.dart';
import 'presentation/blend_screen.dart';
import 'data/ads.dart';
import 'presentation/language.dart';
import 'presentation/recipes_screen.dart';
import 'data/database.dart';
import 'data/providers.dart';
import 'presentation/settings_screen.dart';
import 'presentation/home_screen.dart';
import 'presentation/scentory_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: ScentoryApp()));
}

class ScentoryApp extends ConsumerStatefulWidget {
  const ScentoryApp({super.key});
  @override
  ConsumerState<ScentoryApp> createState() => _ScentoryAppState();
}

class _ScentoryAppState extends ConsumerState<ScentoryApp>
    with WidgetsBindingObserver {
  bool _adsLaunchRefreshStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_adsLaunchRefreshStarted) return;
    _adsLaunchRefreshStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = ref.read(adsControllerProvider);
      if (controller.adultSelected && controller.adsEnabled) {
        controller.refreshConsent();
      }
    });
  }

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  late final router = GoRouter(
    routes: [
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/blend',
        builder: (_, state) =>
            BlendScreen(stored: state.extra as StoredRecipe?),
      ),
      GoRoute(
        path: '/recipes',
        builder: (_, _) => const RecipesScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) =>
                RecipeScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: '/catalog',
        builder: (_, _) => const CatalogScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) =>
                IngredientScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preference = ref.watch(languagePreferenceProvider).value ?? 'ko';
    final english =
        preference == 'en' ||
        (preference == 'system' &&
            View.of(context).platformDispatcher.locale.languageCode == 'en');
    return Language(
      english: english,
      toggle: () => ref
          .read(languagePreferenceProvider.notifier)
          .choose(english ? 'ko' : 'en'),
      child: MaterialApp.router(
        title: 'Scentory',
        locale: preference == 'system' ? null : Locale(english ? 'en' : 'ko'),
        localeResolutionCallback: (locale, supported) =>
            Locale(locale?.languageCode == 'en' ? 'en' : 'ko'),
        supportedLocales: const [Locale('ko'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: scentoryTheme(Brightness.light),
        darkTheme: scentoryTheme(Brightness.dark),
        routerConfig: router,
      ),
    );
  }
}
