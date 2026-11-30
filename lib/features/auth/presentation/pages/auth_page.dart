import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../auth_validators.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.initialRegister = false});

  final bool initialRegister;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  late bool register;
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();

  @override
  void initState() {
    super.initState();
    register = widget.initialRegister;
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  void submit() {
    if (!formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
      register
          ? AuthRegisterRequested(
              email: email.text.trim(),
              password: password.text,
            )
          : AuthLoginRequested(
              email: email.text.trim(),
              password: password.text,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) => current is! AuthLoading,
      builder: (context, state) {
        final loading = state is AuthLoading;
        return BlocListener<AuthBloc, AuthState>(
          listener: (context, authState) {
            if (authState is AuthUnauthenticated && authState.message != null) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(authState.message!),
                    action: authState.expired
                        ? SnackBarAction(
                            label: 'Volver a iniciar sesión',
                            onPressed: () {},
                          )
                        : null,
                  ),
                );
            }
          },
          child: Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 64,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          register ? 'Crear cuenta' : 'Iniciar sesión',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          key: const Key('auth-email'),
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Correo',
                            border: OutlineInputBorder(),
                          ),
                          validator: AuthValidators.email,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('auth-password'),
                          controller: password,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Contraseña',
                            border: OutlineInputBorder(),
                          ),
                          validator: AuthValidators.password,
                        ),
                        if (register) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('auth-confirmation'),
                            controller: confirmation,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Confirmar contraseña',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) => AuthValidators.confirmation(
                              value,
                              password.text,
                            ),
                          ),
                        ] else
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: loading
                                  ? null
                                  : () {
                                      if (AuthValidators.email(email.text) !=
                                          null) {
                                        formKey.currentState!.validate();
                                        return;
                                      }
                                      context.read<AuthBloc>().add(
                                        AuthPasswordResetRequested(
                                          email.text.trim(),
                                        ),
                                      );
                                    },
                              child: const Text('¿Olvidaste tu contraseña?'),
                            ),
                          ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: loading ? null : submit,
                          child: loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(register ? 'Registrarme' : 'Ingresar'),
                        ),
                        TextButton(
                          onPressed: () => setState(() => register = !register),
                          child: Text(
                            register
                                ? 'Ya tengo una cuenta'
                                : 'Crear una cuenta',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
