import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/visoes/escolha_horario.dart';
import '../../models/visoes/horario_vaga.dart';
import '../../models/visoes/servico_oferta.dart';
import '../../repositories/repository_exception.dart';
import '../../repositories/servico_repository.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/faixa_datas.dart';
import '../../widgets/horario_item.dart';
import '../../widgets/locus_button.dart';

/// Escolha de horário: faixa de datas + horários do dia escolhido.
class HorariosScreen extends StatefulWidget {
  const HorariosScreen({super.key, required this.idOferta});

  final int idOferta;

  /// Quantos dias à frente mostramos na faixa de datas.
  static const diasExibidos = 14;

  @override
  State<HorariosScreen> createState() => _HorariosScreenState();
}

class _HorariosScreenState extends State<HorariosScreen> {
  bool _carregando = true;
  String? _erro;
  ServicoOferta? _servico;
  List<HorarioVaga> _horarios = [];

  late final List<DateTime> _dias;
  late DateTime _diaSelecionado;
  HorarioVaga? _horarioSelecionado;

  @override
  void initState() {
    super.initState();
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    _dias = List.generate(
      HorariosScreen.diasExibidos + 1,
      (i) => DateTime(hoje.year, hoje.month, hoje.day + i),
    );
    _diaSelecionado = hoje;
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final repo = context.read<ServicoRepository>();
      final resultados = await Future.wait<Object>([
        repo.buscarServico(widget.idOferta),
        repo.listarHorarios(widget.idOferta),
      ]);
      if (!mounted) return;
      setState(() {
        _servico = resultados[0] as ServicoOferta;
        _horarios = resultados[1] as List<HorarioVaga>;
        _horarioSelecionado = null;
        // Já abre no primeiro dia que tem horário livre.
        _diaSelecionado = _dias.firstWhere(
          (d) => _livresNoDia(d).isNotEmpty,
          orElse: () => _dias.first,
        );
      });
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  List<HorarioVaga> _livresNoDia(DateTime dia) => _horarios
      .where((h) => h.livre && Formatadores.mesmoDia(h.inicio, dia))
      .toList();

  /// Horários do dia que aparecem na tela: livres e ocupados.
  /// Os fechados pela clínica (cancelado) não aparecem.
  List<HorarioVaga> _horariosDoDia(DateTime dia) => _horarios
      .where(
        (h) =>
            Formatadores.mesmoDia(h.inicio, dia) &&
            h.status != StatusServicoHorario.cancelado,
      )
      .toList();

  void _continuar() {
    context.push(
      Rotas.agendamentoConfirmar(widget.idOferta),
      // `extra` leva objetos para a próxima tela.
      extra: EscolhaHorario(servico: _servico!, horario: _horarioSelecionado!),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escolha o horário')),
      body: _corpo(),
      bottomNavigationBar: _servico == null
          ? null
          : SafeArea(
              child: Container(
                padding: AppSpacing.tela,
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.borda)),
                ),
                child: LocusButton(
                  label: _horarioSelecionado == null
                      ? 'Selecione um horário'
                      : 'Continuar',
                  onPressed: _horarioSelecionado == null ? null : _continuar,
                ),
              ),
            ),
    );
  }

  Widget _corpo() {
    if (_carregando && _servico == null) return const EstadoCarregando();
    if (_servico == null) {
      return EstadoErro(
        mensagem: _erro ?? 'Não foi possível carregar os horários.',
        onTentarNovamente: _carregar,
      );
    }

    final doDia = _horariosDoDia(_diaSelecionado);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Text(_servico!.servico.nome, style: AppTextStyles.subtitulo),
        ),
        FaixaDatas(
          dias: _dias,
          selecionado: _diaSelecionado,
          ativo: (d) => _livresNoDia(d).isNotEmpty,
          onSelecionar: (d) => setState(() {
            _diaSelecionado = d;
            _horarioSelecionado = null;
          }),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, 0, 0),
          child: LegendaVagas(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Text(
            Formatadores.dataPorExtenso(_diaSelecionado),
            style: AppTextStyles.corpoForte,
          ),
        ),
        Expanded(
          child: doDia.isEmpty
              ? const EstadoVazio(
                  icone: Icons.event_busy,
                  titulo: 'Sem atendimento neste dia',
                  mensagem: 'Escolha outra data na faixa acima.',
                )
              : RefreshIndicator(
                  onRefresh: _carregar,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    itemCount: doDia.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, i) {
                      final h = doDia[i];
                      final p = h.profissional;
                      return HorarioItem(
                        faixa: '${h.horario.horaInicio} – ${h.horario.horaFim}',
                        profissional: p == null
                            ? null
                            : '${p.nome} — ${p.tipoVinculo.label}',
                        ocupado: !h.livre,
                        selecionado: _horarioSelecionado?.id == h.id,
                        onTap: () => setState(() => _horarioSelecionado = h),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
