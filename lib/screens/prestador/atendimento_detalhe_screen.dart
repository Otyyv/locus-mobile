import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/visoes/agendamento_detalhado.dart';
import '../../providers/agenda_prestador_provider.dart';
import '../../repositories/agendamento_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/secao_titulo.dart';
import '../../widgets/status_chip.dart';

/// Detalhe de um atendimento (visão do prestador), com as ações
/// "Marcar como realizado" e "Marcar falta".
class AtendimentoDetalheScreen extends StatefulWidget {
  const AtendimentoDetalheScreen({super.key, required this.idAgendamento});

  final int idAgendamento;

  @override
  State<AtendimentoDetalheScreen> createState() =>
      _AtendimentoDetalheScreenState();
}

class _AtendimentoDetalheScreenState extends State<AtendimentoDetalheScreen> {
  AgendamentoDetalhado? _atendimento;
  bool _carregando = true;
  String? _erro;
  String? _processando; // "realizado" ou "falta"

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (!mounted) return; // a tela pode ter sido fechada durante uma ação
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final a = await context.read<AgendamentoRepository>().buscar(
        widget.idAgendamento,
      );
      // O prestador pode ter saído da tela enquanto carregava.
      if (!mounted) return;
      setState(() => _atendimento = a);
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _registrar({required bool falta}) async {
    final a = _atendimento!;
    if (falta) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Registrar falta?'),
          content: Text(
            '${a.paciente.nome} não compareceu em '
            '${Formatadores.dataHora(a.inicio)}.\n\n'
            'O paciente receberá um aviso no app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Voltar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Registrar falta'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    setState(() => _processando = falta ? 'falta' : 'realizado');
    final mensageiro = ScaffoldMessenger.of(context);
    final agenda = context.read<AgendaPrestadorProvider>();
    try {
      // Pelo provider da agenda: assim a lista do dia também é atualizada.
      if (falta) {
        await agenda.marcarFalta(a.id);
      } else {
        await agenda.marcarRealizado(a.id);
      }
      mensageiro.showSnackBar(
        SnackBar(
          content: Text(falta ? 'Falta registrada.' : 'Atendimento realizado.'),
        ),
      );
      await _carregar();
    } on RepositoryException catch (e) {
      mensageiro.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = _atendimento;
    return Scaffold(
      appBar: AppBar(title: const Text('Atendimento')),
      body: a != null
          ? _conteudo(a)
          : _carregando
          ? const EstadoCarregando()
          : EstadoErro(
              mensagem: _erro ?? 'Não foi possível carregar o atendimento.',
              onTentarNovamente: _carregar,
            ),
      bottomNavigationBar: a == null
          ? null
          : SafeArea(
              child: Container(
                padding: AppSpacing.tela,
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.borda)),
                ),
                child: _acoes(a),
              ),
            ),
    );
  }

  Widget _conteudo(AgendamentoDetalhado a) {
    final profissional = a.profissional;
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        padding: AppSpacing.tela,
        children: [
          Text(a.paciente.nome, style: AppTextStyles.titulo),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip.agendamento(a.status),
          ),

          const SecaoTitulo('Paciente'),
          LocusCard(
            child: Column(
              children: [
                _Linha(Icons.phone_outlined, 'Telefone', a.paciente.telefone),
                _Linha(Icons.mail_outline, 'E-mail', a.paciente.email),
                _Linha(
                  Icons.badge_outlined,
                  'Tipo de usuário',
                  a.paciente.tipoUsuario.label,
                ),
              ],
            ),
          ),

          const SecaoTitulo('Atendimento'),
          LocusCard(
            child: Column(
              children: [
                _Linha(
                  Icons.medical_services_outlined,
                  'Serviço',
                  a.servico.nome,
                ),
                _Linha(
                  Icons.calendar_today_outlined,
                  'Data',
                  Formatadores.dataPorExtenso(a.inicio),
                ),
                _Linha(
                  Icons.schedule,
                  'Horário',
                  '${a.horario.horaInicio} às ${a.horario.horaFim}',
                ),
                if (profissional != null)
                  _Linha(
                    Icons.person_outline,
                    'Profissional',
                    '${profissional.nome} (${profissional.tipoVinculo.label})',
                  ),
                _Linha(
                  Icons.history,
                  'Agendado em',
                  Formatadores.data(a.agendamento.dataSolicitacao),
                ),
                if (a.agendamento.dataCheckin != null)
                  _Linha(
                    Icons.how_to_reg,
                    'Check-in',
                    'Chegou às ${Formatadores.hora(a.agendamento.dataCheckin!)}',
                  ),
              ],
            ),
          ),

          const SecaoTitulo('Observações do paciente'),
          Text(
            a.agendamento.observacoes ?? 'Nenhuma observação.',
            style: a.agendamento.observacoes == null
                ? AppTextStyles.legenda
                : AppTextStyles.corpo,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  /// Ações de baixo, conforme o status e o horário do atendimento.
  Widget _acoes(AgendamentoDetalhado a) {
    if (a.podeRegistrarAtendimento) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LocusButton(
            label: 'Marcar como realizado',
            icone: Icons.check,
            carregando: _processando == 'realizado',
            onPressed: _processando == null
                ? () => _registrar(falta: false)
                : null,
          ),
          const SizedBox(height: AppSpacing.xs),
          LocusButton.secundario(
            label: 'Marcar falta',
            icone: Icons.person_off_outlined,
            carregando: _processando == 'falta',
            onPressed: _processando == null
                ? () => _registrar(falta: true)
                : null,
          ),
        ],
      );
    }

    final String texto;
    if (a.status.isAtivo) {
      texto =
          'Você poderá registrar presença ou falta a partir de '
          '${Formatadores.dataHora(a.inicio)}.';
    } else {
      texto = 'Atendimento registrado como "${a.status.label}".';
    }
    return Row(
      children: [
        const Icon(Icons.info_outline, color: AppColors.textoSecundario),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(texto, style: AppTextStyles.corpo)),
      ],
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.icone, this.rotulo, this.valor);

  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icone, color: AppColors.textoSecundario, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rotulo.toUpperCase(), style: AppTextStyles.rotulo),
                Text(valor, style: AppTextStyles.corpo),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
