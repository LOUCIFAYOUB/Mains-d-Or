import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../data/service/auth_service.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';

// Écran d'accueil temporaire (on le fera à la prochaine étape)
class HomeScreenPlaceholder extends StatelessWidget {
  const HomeScreenPlaceholder({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accueil - Boutiques')),
      body: Center(
        child: ElevatedButton(
          onPressed: () => context.read<AuthBloc>().add(AuthSignOutRequested()),
          child: const Text('Se déconnecter'),
        ),
      ),
    );
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
    GoRoute(path: '/', builder: (context, state) => const HomeScreenPlaceholder()),
  ],
);

// On crée une classe pour injecter le AuthBloc globalement
class MainDorApp extends StatelessWidget {
  const MainDorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthBloc(AuthService())..add(AuthCheckRequested()),
      child: MaterialApp.router(
        title: "Mains d'Or",
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFFB5838D)),
        routerConfig: appRouter,
      ),
    );
  }
}