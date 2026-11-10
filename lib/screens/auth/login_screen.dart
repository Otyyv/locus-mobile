import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/dados_exemplo.dart';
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
      setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _preencher(UsuarioDemo demo) {
    setState(() {
      _emailController.text = demo.email;
      _senhaController.text = demo.senha;
      _erro = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Login seguro: avisa quando a saída foi automática, por inatividade.
    final expirou = context.watch<SessaoProvider>().saiuPorInatividade;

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
                  onPressed: _entrar,
                ),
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
                const SizedBox(height: AppSpacing.lg),
                _PainelDemonstracao(onSelecionar: _preencher),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lista os usuários de exemplo. Tocar em um preenche e-mail e senha.
/// (Remover quando o app usar a API real.)
class _PainelDemonstracao extends StatelessWidget {
  const _PainelDemonstracao({required this.onSelecionar});

  final ValueChanged<UsuarioDemo> onSelecionar;

  @override
  Widget build(BuildContext context) {
    return LocusCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.science_outlined,
                color: AppColors.verde,
                size: 18,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('MODO DEMONSTRAÇÃO', style: AppTextStyles.rotulo),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Toque em um usuário para preencher. Senha de todos: '
            '${usuariosDemonstracao.first.senha}',
            style: AppTextStyles.legenda,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final demo in usuariosDemonstracao)
            InkWell(
              onTap: () => onSelecionar(demo),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(demo.email, style: AppTextStyles.corpoForte),
                          Text(demo.perfil, style: AppTextStyles.legenda),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textoSecundario,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
