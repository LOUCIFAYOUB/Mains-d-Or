import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_cubit.dart';

class AuthTestApp extends StatelessWidget {
  const AuthTestApp({super.key, this.catalogueBuilder});

  final WidgetBuilder? catalogueBuilder;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: "Main d'Or",
    debugShowCheckedModeBanner: false,
    home: AuthTestScreen(catalogueBuilder: catalogueBuilder),
  );
}

class AuthTestScreen extends StatefulWidget {
  const AuthTestScreen({super.key, this.catalogueBuilder});

  final WidgetBuilder? catalogueBuilder;

  @override
  State<AuthTestScreen> createState() => _AuthTestScreenState();
}

class _AuthTestScreenState extends State<AuthTestScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  String _result(AuthViewState state) {
    if (state.isSubmitting) return 'Please wait…';
    final failure = state.failure;
    if (failure != null) return failure.message;

    switch (state.notice) {
      case AuthNotice.confirmEmail:
        return 'Check your email for a confirmation link, then sign in.';
      case AuthNotice.resetEmailRequested:
        return 'If the account can receive a reset email, check its inbox.';
      case AuthNotice.passwordUpdated:
        return 'Password updated.';
      case null:
        break;
    }

    return switch (state.profileStatus) {
      ProfileStatus.idle => 'Not logged in',
      ProfileStatus.loading => 'Logged in. Loading profile…',
      ProfileStatus.ready => 'Logged in\nRole: ${state.profile?.role?.name}',
      ProfileStatus.missing => 'Logged in. Profile not available.',
      ProfileStatus.unknownRole => 'Logged in. Profile role is unavailable.',
      ProfileStatus.failed => 'Logged in. Could not load profile.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Main d'Or"),
        actions: [
          if (widget.catalogueBuilder case final builder?)
            Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    Navigator.of(context)
                        .push<void>(MaterialPageRoute(builder: builder)),
                child: const Text('Test Catalogue'),
              ),
            ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: 350,
            child: BlocBuilder<AuthCubit, AuthViewState>(
              builder: (context, state) {
                final auth = context.read<AuthCubit>();
                final canSubmit = !state.isSubmitting;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!state.isAuthenticated) ...[
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Name (registration only)',
                        ),
                      ),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email'),
                      ),
                      TextField(
                        controller: passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: canSubmit
                            ? () async {
                                await auth.signIn(
                                  email: emailController.text,
                                  password: passwordController.text,
                                );
                                if (mounted && auth.state.isAuthenticated) {
                                  passwordController.clear();
                                }
                              }
                            : null,
                        child: const Text('Test Login'),
                      ),
                      TextButton(
                        onPressed: canSubmit
                            ? () async {
                                await auth.signUp(
                                  name: nameController.text,
                                  email: emailController.text,
                                  password: passwordController.text,
                                );
                                if (mounted && auth.state.failure == null) {
                                  passwordController.clear();
                                }
                              }
                            : null,
                        child: const Text('Test Registration'),
                      ),
                      if (auth.canRequestPasswordReset)
                        TextButton(
                          onPressed: canSubmit
                              ? () => auth.requestPasswordReset(
                                  email: emailController.text,
                                )
                              : null,
                          child: const Text('Test Password Reset Email'),
                        ),
                    ] else ...[
                      ElevatedButton(
                        onPressed: canSubmit ? auth.signOut : null,
                        child: const Text('Test Logout'),
                      ),
                      if (state.profileStatus == ProfileStatus.failed ||
                          state.profileStatus == ProfileStatus.missing ||
                          state.profileStatus == ProfileStatus.unknownRole)
                        TextButton(
                          onPressed: canSubmit ? auth.refreshProfile : null,
                          child: const Text('Retry Profile'),
                        ),
                    ],
                    const SizedBox(height: 20),
                    Text(_result(state), textAlign: TextAlign.center),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
