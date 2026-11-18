import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'providers/sessao_provider.dart';
import 'routes/app_router.dart';
import 'theme/app_theme.dart';

/// Widget raiz do app: aplica o tema e as rotas.
class LocusApp extends StatefulWidget {
  const LocusApp({super.key});

  @override
  State<LocusApp> createState() => _LocusAppState();
}

class _LocusAppState extends State<LocusApp> {
  // O roteador é criado uma única vez (e não a cada reconstrução).
  late final GoRouter _router = criarRouter(context.read<SessaoProvider>());

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Locus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.escuro,
      routerConfig: _router,
    );
  }
}
