import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/instituicao.dart';
import '../../models/profissional.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../../models/visoes/item_lista_espera.dart';
import '../../models/visoes/servico_oferta.dart';
import '../../providers/avisos_provider.dart';
import '../../providers/servicos_provider.dart';
import '../../providers/sessao_provider.dart';
import '../../repositories/agendamento_repository.dart';
import '../../repositories/lista_espera_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../repositories/servico_repository.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/categoria_icone.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/secao_titulo.dart';
import '../../widgets/status_chip.dart';

/// Ficha do serviço: informações completas e a ação principal
/// ("Ver horários" ou "Entrar na lista de espera"), conforme as vagas.
class ServicoDetalheScreen extends StatefulWidget {
  const ServicoDetalheScreen({super.key, required this.idOferta});

  final int idOferta;

  @override
  State<ServicoDetalheScreen> createState() => _ServicoDetalheScreenState();
}

class _ServicoDetalheScreenState extends State<ServicoDetalheScreen> {
  bool _carregando = true;
  String? _erro;
  bool _processando = false; // entrando/saindo da fila

  ServicoOferta? _servico;
  Instituicao? _instituicao;
  ItemListaEspera? _minhaFila; // se o paciente está na fila deste serviço
  AgendamentoDetalhado? _meuAgendamento; // agendamento ativo neste serviço

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  int get _idUsuario => context.read<SessaoProvider>().usuario!.id;

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      // Faz as 4 buscas ao mesmo tempo e espera todas terminarem.
      // O resultado vem numa lista, na mesma ordem das chamadas.
      final resultados = await Future.wait<Object>([
        context.read<ServicoRepository>().buscarServico(widget.idOferta),
        context.read<ServicoRepository>().buscarInstituicao(),
        context.read<ListaEsperaRepository>().listarDoPaciente(_idUsuario),
        context.read<AgendamentoRepository>().listarDoPaciente(_idUsuario),
      ]);
      final filas = resultados[2] as List<ItemListaEspera>;
      final agendamentos = resultados[3] as List<AgendamentoDetalhado>;

      setState(() {
        _servico = resultados[0] as ServicoOferta;
        _instituicao = resultados[1] as Instituicao;
        _minhaFila = filas
            .where((f) => f.entrada.idInstituicaoServico == widget.idOferta)
            .firstOrNull;
        _meuAgendamento = agendamentos
            .where((a) => a.oferta.id == widget.idOferta && a.isFuturo)
            .firstOrNull;
      });
    } on RepositoryException catch (e) {
      setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  /// Atualiza outras telas que mostram dados afetados pela ação.
  void _atualizarOutrasTelas() {
    context.read<AvisosProvider>().carregar();
    context.read<ServicosProvider>().carregar();
  }

  Future<void> _entrarNaFila() async {
    final confirmou = await _confirmar(
      titulo: 'Entrar na lista de espera?',
      mensagem:
          'As vagas deste serviço estão esgotadas no semestre. '
          'Quando uma vaga abrir, você recebe um aviso no app e poderá '
          'escolher um horário.',
      acao: 'Entrar',
    );
    if (!confirmou || !mounted) return;

    await _executar(() async {
      await context.read<ListaEsperaRepository>().entrar(
        idUsuario: _idUsuario,
        idInstituicaoServico: widget.idOferta,
      );
    }, sucesso: 'Você entrou na lista de espera!');
  }

  Future<void> _sairDaFila() async {
    final confirmou = await _confirmar(
      titulo: 'Sair da lista de espera?',
      mensagem: 'Você perderá sua posição na fila.',
      acao: 'Sair da fila',
    );
    if (!confirmou || !mounted) return;

    await _executar(() async {
      await context.read<ListaEsperaRepository>().sair(_minhaFila!.id);
    }, sucesso: 'Você saiu da lista de espera.');
  }

  /// Executa uma ação, mostra o resultado e recarrega a ficha.
  Future<void> _executar(
    Future<void> Function() acao, {
    required String sucesso,
  }) async {
    setState(() => _processando = true);
    final mensageiro = ScaffoldMessenger.of(context);
    try {
      await acao();
      mensageiro.showSnackBar(SnackBar(content: Text(sucesso)));
      _atualizarOutrasTelas();
      await _carregar();
    } on RepositoryException catch (e) {
      mensageiro.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<bool> _confirmar({
    required String titulo,
    required String mensagem,
    required String acao,
  }) async {
    final resposta = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(mensagem),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(acao),
          ),
        ],
      ),
    );
    return resposta ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final servico = _servico;

    return Scaffold(
      appBar: AppBar(title: const Text('Serviço')),
      body: _corpo(),
      // Área fixa embaixo com a ação principal.
      bottomNavigationBar: servico == null
          ? null
          : SafeArea(
              child: Container(
                padding: AppSpacing.tela,
                decoration: const BoxDecoration(
                  color: AppColors.fundo,
                  border: Border(top: BorderSide(color: AppColors.borda)),
                ),
                child: _acaoPrincipal(servico),
              ),
            ),
    );
  }

  /// Carregando, erro ou o conteúdo da ficha.
  Widget _corpo() {
    if (_servico != null) return _conteudo(_servico!);
    if (_carregando) return const EstadoCarregando();
    return EstadoErro(
      mensagem: _erro ?? 'Não foi possível carregar o serviço.',
      onTentarNovamente: _carregar,
    );
  }

  Widget _conteudo(ServicoOferta s) {
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        padding: AppSpacing.tela,
        children: [
          // Cabeçalho
          Row(
            children: [
              CategoriaAvatar(s.servico.categoria, tamanho: 56),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.servico.nome, style: AppTextStyles.titulo),
                    Text(
                      s.servico.categoria.label,
                      style: AppTextStyles.legenda,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusChip(
                label: Formatadores.custo(s.oferta),
                tom: s.oferta.tipoCusto == TipoCusto.gratuito
                    ? StatusTom.sucesso
                    : StatusTom.neutro,
                icone: Icons.payments_outlined,
              ),
              StatusChip.vagas(s),
            ],
          ),

          const SecaoTitulo('Sobre o serviço'),
          Text(s.servico.descricao, style: AppTextStyles.corpo),

          const SecaoTitulo('Público atendido'),
          Text(s.oferta.publicoAtendido, style: AppTextStyles.corpo),

          const SecaoTitulo('Orientações para o atendimento'),
          LocusCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: AppColors.verde),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    s.servico.orientacoes,
                    style: AppTextStyles.corpo,
                  ),
                ),
              ],
            ),
          ),

          const SecaoTitulo('Vagas no semestre'),
          Text(
            '${s.vagasOcupadas} de ${s.oferta.vagasSemestre} vagas ocupadas',
            style: AppTextStyles.corpo,
          ),
          if (s.pessoasNaFila > 0)
            Text(
              s.pessoasNaFila == 1
                  ? '1 pessoa na lista de espera'
                  : '${s.pessoasNaFila} pessoas na lista de espera',
              style: AppTextStyles.legenda,
            ),

          const SecaoTitulo('Profissionais'),
          for (final p in s.profissionais) _ProfissionalItem(p),

          if (_instituicao != null) ...[
            const SecaoTitulo('Local'),
            Text(_instituicao!.nome, style: AppTextStyles.corpoForte),
            Text(_instituicao!.endereco, style: AppTextStyles.corpo),
            const SizedBox(height: AppSpacing.xxs),
            Text(s.oferta.formaContato, style: AppTextStyles.legenda),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  /// O botão de baixo depende da situação do paciente neste serviço.
  Widget _acaoPrincipal(ServicoOferta s) {
    final agendamento = _meuAgendamento;
    final fila = _minhaFila;

    // 1) Já tem agendamento ativo neste serviço.
    if (agendamento != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Você já tem atendimento marcado em '
            '${Formatadores.dataComDiaSemana(agendamento.inicio)} às '
            '${Formatadores.hora(agendamento.inicio)}.',
            style: AppTextStyles.corpo,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          LocusButton.secundario(
            label: 'Ver meus agendamentos',
            onPressed: () => context.go(Rotas.pacienteAgendamentos),
          ),
        ],
      );
    }

    // 2) Recebeu uma vaga da lista de espera.
    if (fila?.entrada.status == StatusListaEspera.vagaOfertada) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '🎉 Abriu uma vaga para você!',
            style: AppTextStyles.corpoForte.copyWith(color: AppColors.verde),
          ),
          const SizedBox(height: AppSpacing.sm),
          LocusButton(
            label: 'Ver horários',
            onPressed: () => context.push(Rotas.servicoHorarios(s.id)),
          ),
        ],
      );
    }

    // 3) Está aguardando na fila.
    if (fila != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Você está na lista de espera: ${fila.posicao}ª posição.',
            style: AppTextStyles.corpo,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          LocusButton.secundario(
            label: 'Sair da lista de espera',
            carregando: _processando,
            onPressed: _sairDaFila,
          ),
        ],
      );
    }

    // 4) Há vagas: pode escolher horário. 5) Sem vagas: lista de espera.
    return s.temVagaLivre
        ? LocusButton(
            label: 'Ver horários',
            icone: Icons.schedule,
            onPressed: () => context.push(Rotas.servicoHorarios(s.id)),
          )
        : LocusButton(
            label: 'Entrar na lista de espera',
            icone: Icons.hourglass_empty,
            carregando: _processando,
            onPressed: _entrarNaFila,
          );
  }
}

class _ProfissionalItem extends StatelessWidget {
  const _ProfissionalItem(this.profissional);

  final Profissional profissional;

  @override
  Widget build(BuildContext context) {
    final docente = profissional.tipoVinculo == TipoVinculo.docenteSupervisor;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: docente
                ? AppColors.verdeSuave
                : AppColors.superficieAlta,
            child: Icon(
              docente ? Icons.verified_outlined : Icons.school_outlined,
              size: 20,
              color: docente ? AppColors.verde : AppColors.textoSecundario,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profissional.nome, style: AppTextStyles.corpoForte),
                Text(
                  '${profissional.tipoVinculo.label} • '
                  '${profissional.registroProfissional}',
                  style: AppTextStyles.legenda,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
