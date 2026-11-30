import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/navigation/app_routes.dart';

class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key, required this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ruta no encontrada')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_off_outlined, size: 64),
              const SizedBox(height: 16),
              const Text(
                'La ruta solicitada no existe.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go(AppRoutes.home.path),
                child: const Text('Ir al inicio'),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.login.path),
                child: const Text('Ir al acceso'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
