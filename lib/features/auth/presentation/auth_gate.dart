import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../wallet/presentation/pages/wallet_home_page.dart';
import '../../../core/config/firebase_status.dart';
import 'bloc/auth_bloc.dart';
import 'bloc/auth_state.dart';
import 'pages/auth_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated && state.message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message!),
                action: state.expired
                    ? SnackBarAction(
                        label: 'Volver a iniciar sesión',
                        onPressed: () {},
                      )
                    : null,
              ),
            );
        }
        if (state is AuthAuthenticated && state.message != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        buildWhen: (previous, current) =>
            previous is AuthInitial ||
            current is AuthInitial ||
            current is AuthAuthenticated ||
            current is AuthUnauthenticated,
        builder: (context, state) {
          if (state is AuthInitial || state is AuthLoading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (state is AuthAuthenticated) {
            return WalletHomePage(firebaseStatus: firebaseStatus);
          }
          return const AuthPage();
        },
      ),
    );
  }
}
