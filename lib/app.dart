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
      builder: (context, child) => _LarguraDeCelular(child: child!),
    );
  }
}

/// Na versão web, em telas largas (computador), mostra o app com a
/// largura de um celular, centralizado. No celular não muda nada.
class _LarguraDeCelular extends StatelessWidget {
  const _LarguraDeCelular({required this.child});

  final Widget child;

  static const _larguraMaxima = 440.0;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    if (largura <= _larguraMaxima + 80) return child;
    return ColoredBox(
      color: const Color(0xFF0B0C0B),
      child: Center(
        child: Container(
          width: _larguraMaxima,
          decoration: BoxDecoration(
            border: Border.symmetric(
              vertical: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: Size(_larguraMaxima, MediaQuery.sizeOf(context).height),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
