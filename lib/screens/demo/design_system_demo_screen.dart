import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/locus_filter_chip.dart';
import '../../widgets/locus_logo.dart';
import '../../widgets/locus_text_field.dart';
import '../../widgets/status_chip.dart';

/// Tela TEMPORÁRIA para conferir o design system no celular.
/// Será removida quando as telas reais estiverem prontas.
class DesignSystemDemoScreen extends StatefulWidget {
  const DesignSystemDemoScreen({super.key});

  @override
  State<DesignSystemDemoScreen> createState() => _DesignSystemDemoScreenState();
}

class _DesignSystemDemoScreenState extends State<DesignSystemDemoScreen> {
  // A chave do Form permite validar todos os campos de uma vez.
  final _formKey = GlobalKey<FormState>();
  final _filtros = [
    'Todos',
    'Psicologia',
    'Fisioterapia',
    'Estética',
    'Odontologia',
  ];
  String _filtroSelecionado = 'Todos';
  bool _carregando = false;
  int _abaAtual = 0;

  Future<void> _simularCarregamento() async {
    setState(() => _carregando = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return; // a tela pode ter sido fechada durante a espera
    setState(() => _carregando = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Agendamento confirmado!')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const LocusLogo(tamanho: 22)),
      body: ListView(
        padding: AppSpacing.tela,
        children: [
          const _Secao('Logo'),
          const Center(child: LocusLogo(tamanho: 40)),

          const _Secao('Cores'),
          const Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _Amostra('verde', AppColors.verde),
              _Amostra('verde-azulado', AppColors.verdeAzulado),
              _Amostra('fundo', AppColors.fundo),
              _Amostra('superfície', AppColors.superficie),
              _Amostra('texto', AppColors.texto),
              _Amostra('secundário', AppColors.textoSecundario),
              _Amostra('info', AppColors.info),
              _Amostra('borda', AppColors.borda),
              _Amostra('erro', AppColors.erro),
            ],
          ),

          const _Secao('Tipografia'),
          Text('Título grande (Sora)', style: AppTextStyles.tituloGrande),
          Text('Título (Sora)', style: AppTextStyles.titulo),
          Text('Subtítulo (Sora)', style: AppTextStyles.subtitulo),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Corpo de texto em Inter. As clínicas-escola da UNIT-PE atendem '
            'a comunidade de graça ou a preço social.',
            style: AppTextStyles.corpo,
          ),
          Text(
            'Legenda em Inter, cor secundária',
            style: AppTextStyles.legenda,
          ),

          const _Secao('Botões'),
          LocusButton(
            label: 'Confirmar agendamento',
            carregando: _carregando,
            onPressed: _simularCarregamento,
          ),
          const SizedBox(height: AppSpacing.sm),
          LocusButton.secundario(label: 'Ver horários', onPressed: () {}),
          const SizedBox(height: AppSpacing.sm),
          LocusButton(
            label: 'Entrar na lista de espera',
            icone: Icons.hourglass_empty,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.sm),
          const LocusButton(label: 'Desabilitado', onPressed: null),

          const _Secao('Campos de texto'),
          Form(
            key: _formKey,
            child: Column(
              children: [
                LocusTextField(
                  label: 'Nome completo',
                  dica: 'Maria da Silva',
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe seu nome'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                LocusTextField(
                  label: 'E-mail',
                  dica: 'voce@email.com',
                  icone: Icons.mail_outline,
                  tipoTeclado: TextInputType.emailAddress,
                  validator: (v) => (v == null || !v.contains('@'))
                      ? 'E-mail inválido'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                LocusTextField(
                  label: 'Senha',
                  icone: Icons.lock_outline,
                  senha: true,
                  validator: (v) => (v == null || v.length < 6)
                      ? 'A senha deve ter pelo menos 6 caracteres'
                      : null,
                ),
                const SizedBox(height: AppSpacing.lg),
                LocusButton.secundario(
                  label: 'Validar campos',
                  onPressed: () => _formKey.currentState!.validate(),
                ),
              ],
            ),
          ),

          const _Secao('Status'),
          const Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusChip(label: 'Agendado', tom: StatusTom.info),
              StatusChip(label: 'Presença confirmada', tom: StatusTom.sucesso),
              StatusChip(label: 'Realizado', tom: StatusTom.neutro),
              StatusChip(label: 'Falta', tom: StatusTom.erro),
              StatusChip(label: 'Cancelado', tom: StatusTom.erro),
              StatusChip(label: 'Vagas disponíveis', tom: StatusTom.sucesso),
              StatusChip(
                label: 'Lista de espera',
                tom: StatusTom.info,
                icone: Icons.hourglass_empty,
              ),
            ],
          ),

          const _Secao('Filtros'),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final filtro in _filtros)
                LocusFilterChip(
                  label: filtro,
                  selecionado: filtro == _filtroSelecionado,
                  onTap: () => setState(() => _filtroSelecionado = filtro),
                ),
            ],
          ),

          const _Secao('Cartões'),
          LocusCard(
            destaque: true,
            onTap: () {},
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PRÓXIMO AGENDAMENTO', style: AppTextStyles.rotulo),
                const SizedBox(height: AppSpacing.xs),
                Text('Psicoterapia individual', style: AppTextStyles.subtitulo),
                const SizedBox(height: AppSpacing.xxs),
                Text('Seg, 12 out • 14:00', style: AppTextStyles.corpo),
                Text('Ana Beatriz (estudante)', style: AppTextStyles.legenda),
                const SizedBox(height: AppSpacing.sm),
                const StatusChip(label: 'Agendado', tom: StatusTom.info),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LocusCard(
            onTap: () {},
            child: Row(
              children: [
                const Icon(Icons.spa_outlined, color: AppColors.verde),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Limpeza de pele', style: AppTextStyles.corpoForte),
                      Text(
                        'Estética • Preço social',
                        style: AppTextStyles.legenda,
                      ),
                    ],
                  ),
                ),
                const StatusChip(label: 'Lista de espera', tom: StatusTom.info),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      // Prévia das abas inferiores (ainda sem navegação real).
      bottomNavigationBar: NavigationBar(
        selectedIndex: _abaAtual,
        onDestinationSelected: (i) => setState(() => _abaAtual = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            label: 'Serviços',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            label: 'Agendamentos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

/// Título de cada seção da demonstração.
class _Secao extends StatelessWidget {
  const _Secao(this.titulo);
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
      child: Text(titulo.toUpperCase(), style: AppTextStyles.rotulo),
    );
  }
}

/// Quadradinho de amostra de cor.
class _Amostra extends StatelessWidget {
  const _Amostra(this.nome, this.cor);
  final String nome;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 40,
          decoration: BoxDecoration(
            color: cor,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.borda),
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(nome, style: AppTextStyles.legenda),
      ],
    );
  }
}
