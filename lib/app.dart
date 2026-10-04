import 'package:flutter/material.dart';

import 'screens/demo/design_system_demo_screen.dart';
import 'theme/app_theme.dart';

/// Widget raiz do app: aplica o tema e define a tela inicial.
class LocusApp extends StatelessWidget {
  const LocusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Locus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.escuro,
      // Temporário: na Etapa 3 entra o go_router com login e rotas.
      home: const DesignSystemDemoScreen(),
    );
  }
}
