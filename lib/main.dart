import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'presentation/catalog_screen.dart';
import 'presentation/blend_screen.dart';
import 'presentation/language.dart';
import 'presentation/recipes_screen.dart';
import 'data/database.dart';

void main() => runApp(const ProviderScope(child: ScentoryApp()));

class ScentoryApp extends StatefulWidget {
  const ScentoryApp({super.key});
  @override
  State<ScentoryApp> createState() => _ScentoryAppState();
}

class _ScentoryAppState extends State<ScentoryApp> {
  bool english = false;
  late final router = GoRouter(
    routes: [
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
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Language(
    english: english,
    toggle: () => setState(() => english = !english),
    child: MaterialApp.router(
      title: 'Scentory',
      locale: Locale(english ? 'en' : 'ko'),
      supportedLocales: const [Locale('ko'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF835C2D)),
        scaffoldBackgroundColor: const Color(0xFFFFF9EF),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFCEAC7D),
          brightness: Brightness.dark,
        ),
      ),
      routerConfig: router,
    ),
  );
}
