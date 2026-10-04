import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Estrutura com abas inferiores, usada pelas áreas do paciente e do
/// prestador. O `navigationShell` (go_router) troca a tela de cada aba.
class AbasScaffold extends StatelessWidget {
  const AbasScaffold({
    super.key,
    required this.navigationShell,
    required this.destinos,
  });

  final StatefulNavigationShell navigationShell;
  final List<NavigationDestination> destinos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        destinations: destinos,
        // Tocar de novo na aba atual volta para a tela inicial dela.
        onDestinationSelected: (indice) => navigationShell.goBranch(
          indice,
          initialLocation: indice == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
