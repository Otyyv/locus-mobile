import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/visoes/escolha_horario.dart';
import '../../models/visoes/foto_anexada.dart';
import '../../providers/agendamentos_paciente_provider.dart';
import '../../providers/avisos_provider.dart';
import '../../providers/servicos_provider.dart';
import '../../providers/sessao_provider.dart';
import '../../repositories/agendamento_repository.dart';
import '../../repositories/documento_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/anexo_encaminhamento.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/lista_verificacao.dart';
import '../../widgets/locus_text_field.dart';
import '../../widgets/mensagem_erro.dart';
import '../../widgets/secao_titulo.dart';

/// Resumo do agendamento antes de confirmar.
/// O agendamento é confirmado NA HORA, sem esperar resposta da clínica.
class ConfirmarAgendamentoScreen extends StatefulWidget {
  const ConfirmarAgendamentoScreen({super.key, required this.escolha});

  final EscolhaHorario escolha;

  @override
  State<ConfirmarAgendamentoScreen> createState() =>
      _ConfirmarAgendamentoScreenState();
}

class _ConfirmarAgendamentoScreenState
    extends State<ConfirmarAgendamentoScreen> {
  final _observacoes = TextEditingController();
  bool _enviando = false;
  String? _erro;

  /// Parte 2: foto do encaminhamento (opcional).
  FotoAnexada? _encaminhamento;

  @override
  void dispose() {
    _observacoes.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    FocusScope.of(context).unfocus();
    final mensageiro = ScaffoldMessenger.of(context);
    final documentos = context.read<DocumentoRepository>();
    // Lidos antes do await: se o paciente sair da tela durante o envio, o
    // agendamento é criado e as outras telas precisam ser atualizadas.
    final agendamentos = context.read<AgendamentosPacienteProvider>();
    final avisos = context.read<AvisosProvider>();
    final servicos = context.read<ServicosProvider>();
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final agendamento = await context.read<AgendamentoRepository>().agendar(
        idUsuario: context.read<SessaoProvider>().usuario!.id,
        idServicoHorario: widget.escolha.horario.id,
        observacoes: _observacoes.text,
      );

      // O horário já está reservado; agora envia a foto, se houver.
      // Se o envio falhar, o agendamento continua valendo.
      final foto = _encaminhamento;
      if (foto != null) {
        try {
          await documentos.enviarEncaminhamento(
            idAgendamento: agendamento.id,
            nomeArquivo: foto.nome,
            bytes: foto.bytes,
          );
          mensageiro.showSnackBar(
            const SnackBar(content: Text('Encaminhamento enviado.')),
          );
        } on RepositoryException catch (e) {
          mensageiro.showSnackBar(
            SnackBar(
              content: Text(
                'Agendamento confirmado, mas o encaminhamento não foi '
                'enviado. ${e.mensagem} Leve o documento no dia.',
              ),
            ),
          );
        }
      }
      // Atualiza as telas que mostram agendamentos, avisos e vagas.
      agendamentos.carregar();
      avisos.carregar();
      servicos.carregar();
      if (!mounted) return;

      // `go` (e não `push`) substitui as telas de horário e confirmação:
      // voltar a partir do sucesso leva para a ficha do serviço.
      context.go(
        Rotas.agendamentoSucesso(widget.escolha.servico.id),
        extra: widget.escolha,
      );
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final servico = widget.escolha.servico;
    final horario = widget.escolha.horario;
    final profissional = horario.profissional;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar agendamento')),
      body: ListView(
        padding: AppSpacing.tela,
        children: [
          LocusCard(
            destaque: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(servico.servico.nome, style: AppTextStyles.titulo),
                const SizedBox(height: AppSpacing.md),
                _Item(
                  Icons.calendar_today_outlined,
                  'Data',
                  Formatadores.dataPorExtenso(horario.inicio),
                ),
                _Item(
                  Icons.schedule,
                  'Horário',
                  '${horario.horario.horaInicio} às ${horario.horario.horaFim}',
                ),
                if (profissional != null)
                  _Item(
                    Icons.person_outline,
                    'Profissional',
                    '${profissional.nome}\n${profissional.tipoVinculo.label} • '
                        '${profissional.registroProfissional}',
                  ),
                _Item(
                  Icons.payments_outlined,
                  'Custo',
                  Formatadores.custo(servico.oferta),
                ),
              ],
            ),
          ),

          const SecaoTitulo('Orientações'),
          LocusCard(child: ListaVerificacao(servico.servico.orientacoes)),

          // Parte 2: foto do encaminhamento pela câmera ou galeria.
          const SecaoTitulo('Documentos'),
          AnexoEncaminhamento(
            anexo: _encaminhamento,
            onAlterado: (foto) => setState(() => _encaminhamento = foto),
          ),

          const SizedBox(height: AppSpacing.lg),
          LocusTextField(
            label: 'Observações (opcional)',
            dica:
                'Ex.: tenho alergia a algum material, uso cadeira de rodas...',
            controller: _observacoes,
            maxLinhas: 3,
          ),

          if (_erro != null) ...[
            const SizedBox(height: AppSpacing.lg),
            MensagemErro(_erro!),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: AppSpacing.tela,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.borda)),
          ),
          child: LocusButton(
            label: 'Confirmar agendamento',
            carregando: _enviando,
            onPressed: _confirmar,
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.icone, this.rotulo, this.valor);

  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: AppColors.verde),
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
