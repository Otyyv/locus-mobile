import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/sessao_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/fundo_brilho.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_logo.dart';
import '../../widgets/mensagem_erro.dart';

/// Login seguro: aparece ao reabrir o app quando a pessoa ativou a
/// biometria. A sessão só é retomada depois da digital.
class DesbloqueioScreen extends StatefulWidget {
  const DesbloqueioScreen({super.key});

  @override
  State<DesbloqueioScreen> createState() => _DesbloqueioScreenState();
}

class _DesbloqueioScreenState extends State<DesbloqueioScreen> {
  bool _carregando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    // Já pede a digital ao abrir a tela.
    WidgetsBinding.instance.addPostFrameCallback((_) => _desbloquear());
  }

  Future<void> _desbloquear() async {
    if (_carregando) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    final ok = await context.read<SessaoProvider>().desbloquear();
    // Se deu certo, o go_router leva para a área da pessoa.
    if (!mounted) return;
    setState(() {
      _carregando = false;
      if (!ok) _erro = 'Não foi possível confirmar sua digital.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final nome = context.watch<SessaoProvider>().usuarioPendente?.nome ?? '';
    final primeiroNome = nome.trim().split(RegExp(r'\s+')).first;

    return Scaffold(
      body: FundoBrilho(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.xl),
                const Center(child: LocusLogo(tamanho: 40)),
                const Spacer(),
                const Icon(Icons.fingerprint, size: 72, color: AppColors.verde),
                const SizedBox(height: AppSpacing.md),
                Text(
                  primeiroNome.isEmpty ? 'Bem-vindo(a) de volta' : 'Olá, $primeiroNome!',
                  style: AppTextStyles.tituloGrande,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Use sua digital para entrar.',
                  style: AppTextStyles.legenda,
                  textAlign: TextAlign.center,
                ),
                if (_erro != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  MensagemErro(_erro!),
                ],
                const Spacer(),
                LocusButton(
                  label: 'Desbloquear com a digital',
                  icone: Icons.fingerprint,
                  carregando: _carregando,
                  onPressed: _desbloquear,
                ),
                const SizedBox(height: AppSpacing.sm),
                LocusButton.secundario(
                  label: 'Entrar com e-mail e senha',
                  onPressed: () =>
                      context.read<SessaoProvider>().entrarComSenha(),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
