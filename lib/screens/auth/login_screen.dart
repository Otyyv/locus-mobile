import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/sessao_provider.dart';
import '../../repositories/repository_exception.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/validadores.dart';
import '../../widgets/fundo_brilho.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/locus_logo.dart';
import '../../widgets/locus_text_field.dart';
import '../../widgets/mensagem_erro.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();

  bool _carregando = false;
  bool _carregandoGoogle = false;
  String? _erro;

  @override
  void dispose() {
    // Controllers precisam ser descartados para liberar memória.
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // fecha o teclado

    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      await context.read<SessaoProvider>().entrar(
        email: _emailController.text,
        senha: _senhaController.text,
      );
      // Não precisamos navegar: o go_router percebe o login e redireciona.
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  /// Abre a página do Google no navegador e volta logado (só pacientes).
  Future<void> _entrarComGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _carregandoGoogle = true;
      _erro = null;
    });
    try {
      await context.read<SessaoProvider>().entrarComGoogle();
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregandoGoogle = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Login seguro: avisa quando a saída foi automática, por inatividade.
    final expirou = context.watch<SessaoProvider>().saiuPorInatividade;
    final aceitaGoogle = context.watch<SessaoProvider>().aceitaGoogle;
    final ocupado = _carregando || _carregandoGoogle;

    return Scaffold(
      // Brilho verde suave no topo (como no Figma).
      body: FundoBrilho(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.xl),
                const Center(child: LocusLogo(tamanho: 40)),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Agendamento nas clínicas-escola da UNIT-PE',
                  style: AppTextStyles.legenda,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Entrar', style: AppTextStyles.tituloGrande),
                if (expirou) ...[
                  const SizedBox(height: AppSpacing.md),
                  LocusCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.timer_off_outlined,
                          color: AppColors.textoSecundario,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Sua sessão expirou por inatividade. '
                            'Entre novamente.',
                            style: AppTextStyles.legenda,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      LocusTextField(
                        label: 'E-mail',
                        dica: 'voce@email.com',
                        icone: Icons.mail_outline,
                        controller: _emailController,
                        tipoTeclado: TextInputType.emailAddress,
                        acaoTeclado: TextInputAction.next,
                        validator: Validadores.email,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LocusTextField(
                        label: 'Senha',
                        icone: Icons.lock_outline,
                        controller: _senhaController,
                        senha: true,
                        acaoTeclado: TextInputAction.done,
                        validator: (v) => Validadores.obrigatorio(v, 'A senha'),
                      ),
                    ],
                  ),
                ),
                if (_erro != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  MensagemErro(_erro!),
                ],
                const SizedBox(height: AppSpacing.lg),
                LocusButton(
                  label: 'Entrar',
                  carregando: _carregando,
                  onPressed: ocupado ? null : _entrar,
                ),
                if (aceitaGoogle) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AppColors.borda)),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        child: Text('ou', style: AppTextStyles.legenda),
                      ),
                      const Expanded(child: Divider(color: AppColors.borda)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LocusButton.secundario(
                    label: 'Entrar com Google',
                    icone: Icons.g_mobiledata,
                    carregando: _carregandoGoogle,
                    onPressed: ocupado ? null : _entrarComGoogle,
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Ainda não tem conta?', style: AppTextStyles.corpo),
                    TextButton(
                      onPressed: () => context.push(Rotas.cadastro),
                      child: const Text('Criar conta'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
