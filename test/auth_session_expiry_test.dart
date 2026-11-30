import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';

void main() {
  test('el cierre voluntario no se marca como expiración', () {
    const state = AuthUnauthenticated(message: 'Sesión cerrada.');

    expect(state.expired, isFalse);
  });

  test('la expiración queda marcada y conserva el aviso', () async {
    final states = <AuthState>[];
    final bloc = AuthBloc(repository: InMemoryAuthRepository());
    final subscription = bloc.stream.listen(states.add);

    bloc.add(const AuthSessionExpired());
    await pumpEventQueue();

    final state = states.last as AuthUnauthenticated;
    expect(state.expired, isTrue);
    expect(state.message, 'Tu sesión expiró. Vuelve a iniciar sesión.');

    await subscription.cancel();
    await bloc.close();
  });
}
