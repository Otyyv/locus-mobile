import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/sessao_provider.dart';

/// Login seguro: conta cada toque como uso do app e, de tempos em tempos
/// (e sempre que o app volta do segundo plano), encerra a sessão se ela
/// ficou parada por mais que o limite do SessaoProvider.
class MonitorInatividade extends StatefulWidget {
  const MonitorInatividade({super.key, required this.child});

  final Widget child;

  @override
  State<MonitorInatividade> createState() => _MonitorInatividadeState();
}

class _MonitorInatividadeState extends State<MonitorInatividade>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _verificar());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _verificar();
  }

  void _verificar() {
    if (!mounted) return;
    context.read<SessaoProvider>().verificarInatividade();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => context.read<SessaoProvider>().registrarAtividade(),
      child: widget.child,
    );
  }
}
