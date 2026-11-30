import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/sessao_provider.dart';
import '../services/monitor_alertas.dart';

/// Liga os alertas de outro celular (MonitorAlertas) quando alguém entra
/// e desliga quando sai. Sem o Supabase não há monitor e nada acontece.
class AlertasDaSessao extends StatefulWidget {
  const AlertasDaSessao({super.key, required this.child});

  final Widget child;

  @override
  State<AlertasDaSessao> createState() => _AlertasDaSessaoState();
}

class _AlertasDaSessaoState extends State<AlertasDaSessao> {
  MonitorAlertas? _monitor;
  SessaoProvider? _sessao;

  @override
  void initState() {
    super.initState();
    _monitor = context.read<MonitorAlertas?>();
    if (_monitor == null) return;
    _sessao = context.read<SessaoProvider>()..addListener(_atualizar);
    _atualizar();
  }

  void _atualizar() {
    final monitor = _monitor;
    final sessao = _sessao;
    if (monitor == null || sessao == null) return;
    final usuario = sessao.usuario;
    if (usuario == null) {
      monitor.parar();
    } else {
      monitor.iniciar(
        usuario,
        idOfertaPrestador: sessao.profissional?.idInstituicaoServico,
      );
    }
  }

  @override
  void dispose() {
    _sessao?.removeListener(_atualizar);
    _monitor?.parar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
