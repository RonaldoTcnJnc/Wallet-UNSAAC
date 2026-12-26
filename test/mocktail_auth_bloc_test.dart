import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late AuthRepository repository;
  late AuthBloc bloc;

  const user = AuthUser(uid: '123', email: 'test@unsaac.edu.pe');

  setUp(() {
    repository = _MockAuthRepository();
    // Comportamiento por defecto para evitar errores si no se configura explícitamente
    when(() => repository.authStateChanges()).thenAnswer((_) => Stream.value(null));
    bloc = AuthBloc(repository: repository);
  });

  tearDown(() {
    bloc.close();
  });

  group('AuthBloc (Mocktail)', () {
    test('el estado inicial es AuthInitial', () {
      expect(bloc.state, const AuthInitial());
    });

    blocTest<AuthBloc, AuthState>(
      'emite [Loading, Authenticated] cuando el login es exitoso',
      setUp: () {
        when(() => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        )).thenAnswer((_) async => user);
      },
      build: () => bloc,
      act: (bloc) => bloc.add(const AuthLoginRequested(
        email: 'test@unsaac.edu.pe',
        password: 'password123',
      )),
      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(user),
      ],
      verify: (_) {
        verify(() => repository.signIn(
          email: 'test@unsaac.edu.pe',
          password: 'password123',
        )).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'emite [Loading, Unauthenticated] cuando las credenciales son inválidas',
      setUp: () {
        when(() => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        )).thenThrow(const AuthException(
          AuthFailureReason.invalidCredentials,
          'Credenciales incorrectas.',
        ));
      },
      build: () => bloc,
      act: (bloc) => bloc.add(const AuthLoginRequested(
        email: 'test@unsaac.edu.pe',
        password: 'wrong',
      )),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: 'Credenciales incorrectas.'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emite [Authenticated] cuando el stream de sesión cambia a un usuario',
      setUp: () {
        when(() => repository.authStateChanges())
            .thenAnswer((_) => Stream.value(user));
      },
      build: () => bloc,
      act: (bloc) => bloc.add(const AuthStarted()),
      // Filtramos el estado inicial del stream si es necesario
      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(user),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emite [Unauthenticated] cuando se solicita cerrar sesión',
      setUp: () {
        when(() => repository.signOut()).thenAnswer((_) async => {});
      },
      build: () => bloc,
      seed: () => const AuthAuthenticated(user),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [
        const AuthUnauthenticated(message: 'Sesión cerrada.'),
      ],
      verify: (_) {
        verify(() => repository.signOut()).called(1);
      },
    );
  });
}
