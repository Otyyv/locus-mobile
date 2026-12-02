import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/visoes/horario_vaga.dart';
import '../../providers/lista_espera_prestador_provider.dart';
import '../../providers/sessao_provider.dart';
import '../../repositories/repository_exception.dart';
import '../../repositories/servico_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/faixa_datas.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/status_chip.dart';

/// Horários de atendimento do serviço do prestador.
/// O interruptor abre (disponível) ou fecha (cancelado) cada horário.
/// Horários já reservados por pacientes não podem ser fechados.
class HorariosPrestadorScreen extends StatefulWidget {
  const HorariosPrestadorScreen({super.key});

  static const diasExibidos = 14;

  @override
  State<HorariosPrestadorScreen> createState() =>
      _HorariosPrestadorScreenState();
}

class _HorariosPrestadorScreenState extends State<HorariosPrestadorScreen> {
  late final List<DateTime> _dias;
  late DateTime _dia;
  List<HorarioVaga> _horarios = [];
  bool _carregando = true;
  String? _erro;
  int? _alterando; // id do horário sendo aberto/fechado

  int get _idOferta => context.read<SessaoProvider>().servicoDoPrestador!.id;

  @override
  void initState() {
    super.initState();
    final agora = DateTime.now();
    _dias = [
      for (var i = 0; i <= HorariosPrestadorScreen.diasExibidos; i++)
        DateTime(agora.year, agora.month, agora.day + i),
    ];
    _dia = _dias.first;
    _carregar(escolherPrimeiroDia: true);
  }

  Future<void> _carregar({bool escolherPrimeiroDia = false}) async {
    if (!mounted) return; // a tela pode ter sido fechada durante uma ação
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final lista = await context.read<ServicoRepository>().listarHorarios(
        _idOferta,
      );
      // O prestador pode ter saído da tela enquanto carregava.
      if (!mounted) return;
      setState(() {
        _horarios = lista;
        if (escolherPrimeiroDia) {
          _dia = _dias.firstWhere(
            (d) => _doDia(d).isNotEmpty,
            orElse: () => _dias.first,
          );
        }
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  List<HorarioVaga> _doDia(DateTime dia) =>
      _horarios.where((h) => Formatadores.mesmoDia(h.inicio, dia)).toList();

  Future<void> _alternar(HorarioVaga h, bool abrir) async {
    setState(() => _alterando = h.id);
    final mensageiro = ScaffoldMessenger.of(context);
    final repo = context.read<ServicoRepository>();
    final listaEspera = context.read<ListaEsperaPrestadorProvider>();
    try {
      if (abrir) {
        await repo.abrirHorario(h.id);
      } else {
        await repo.fecharHorario(h.id);
      }
      mensageiro.showSnackBar(
        SnackBar(
          content: Text(
            '${Formatadores.dataHora(h.inicio)}: '
            '${abrir ? 'horário aberto' : 'horário fechado'}.',
          ),
        ),
      );
      await _carregar();
      // A lista de espera mostra quantos horários livres existem.
      listaEspera.carregar();
    } on RepositoryException catch (e) {
      mensageiro.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _alterando = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Horários de atendimento')),
      body: _corpo(),
    );
  }

  Widget _corpo() {
    if (_carregando && _horarios.isEmpty) return const EstadoCarregando();
    if (_erro != null && _horarios.isEmpty) {
      return EstadoErro(mensagem: _erro!, onTentarNovamente: _carregar);
    }

    final doDia = _doDia(_dia);
    final livres = doDia
        .where((h) => h.status == StatusServicoHorario.disponivel)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FaixaDatas(
          dias: _dias,
          selecionado: _dia,
          ativo: (d) => _doDia(d).isNotEmpty,
          onSelecionar: (d) => setState(() => _dia = d),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.xxs,
          ),
          child: Text(
            Formatadores.dataPorExtenso(_dia),
            style: AppTextStyles.corpoForte,
          ),
        ),
        if (doDia.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              '$livres de ${doDia.length} horários abertos e livres',
              style: AppTextStyles.legenda,
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: doDia.isEmpty
              ? const EstadoVazio(
                  icone: Icons.event_busy,
                  titulo: 'Sem horários neste dia',
                  mensagem: 'O serviço não atende nesta data.',
                )
              : RefreshIndicator(
                  onRefresh: _carregar,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.lg,
                    ),
                    itemCount: doDia.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (_, i) => _itemHorario(doDia[i]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _itemHorario(HorarioVaga h) {
    final reservado = h.status == StatusServicoHorario.reservado;
    final aberto = h.status != StatusServicoHorario.cancelado;

    final StatusChip chip = switch (h.status) {
      StatusServicoHorario.disponivel => const StatusChip(
        label: 'Livre',
        tom: StatusTom.sucesso,
      ),
      StatusServicoHorario.reservado => const StatusChip(
        label: 'Reservado',
        tom: StatusTom.info,
      ),
      StatusServicoHorario.cancelado => const StatusChip(
        label: 'Fechado',
        tom: StatusTom.neutro,
      ),
    };

    return LocusCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${h.horario.horaInicio} – ${h.horario.horaFim}',
                  style: AppTextStyles.subtitulo.copyWith(
                    color: aberto ? AppColors.texto : AppColors.textoSecundario,
                  ),
                ),
                if (h.profissional != null)
                  Text(h.profissional!.nome, style: AppTextStyles.legenda),
                const SizedBox(height: AppSpacing.xxs),
                chip,
              ],
            ),
          ),
          if (_alterando == h.id)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Switch(
              value: aberto,
              // null = desabilitado (horário com paciente não pode fechar).
              onChanged: reservado || _alterando != null
                  ? null
                  : (abrir) => _alternar(h, abrir),
            ),
        ],
      ),
    );
  }
}
