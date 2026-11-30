import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.section});

  final String? section;

  static const validSections = {'theme', 'privacy', 'account'};

  @override
  Widget build(BuildContext context) {
    if (section != null && !validSections.contains(section)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ajustes')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Sección de ajustes no válida.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final selected = section;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (selected != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.tune),
                title: Text(_sectionTitle(selected)),
                subtitle: Text(_sectionDescription(selected)),
              ),
            ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Tema'),
            subtitle: const Text('Claro, oscuro o automático'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.goNamed(
              AppRoutes.settingsSection.name,
              pathParameters: const {'section': 'theme'},
            ),
          ),
          ListTile(
            leading: const Icon(Icons.visibility_outlined),
            title: const Text('Privacidad'),
            subtitle: const Text('Ocultar o mostrar el saldo'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.goNamed(
              AppRoutes.settingsSection.name,
              pathParameters: const {'section': 'privacy'},
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Cuenta'),
            subtitle: const Text('Nombre visible y cierre de sesión'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.goNamed(
              AppRoutes.settingsSection.name,
              pathParameters: const {'section': 'account'},
            ),
          ),
        ],
      ),
    );
  }

  static String _sectionTitle(String section) => switch (section) {
    'theme' => 'Tema',
    'privacy' => 'Privacidad',
    'account' => 'Cuenta',
    _ => 'Ajustes',
  };

  static String _sectionDescription(String section) => switch (section) {
    'theme' => 'Selecciona la apariencia de la aplicación.',
    'privacy' => 'Controla la visualización de importes y saldo.',
    'account' => 'Revisa tu identidad y administra la sesión.',
    _ => 'Sección no disponible.',
  };
}
