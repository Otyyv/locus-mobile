import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/sessao_provider.dart';
import '../../repositories/repository_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/validadores.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/locus_text_field.dart';
import '../../widgets/mensagem_erro.dart';

/// Editar perfil: nome e telefone, e troca de senha.
/// O e-mail não muda, porque é o login.
class EditarPerfilScreen extends StatefulWidget {
  const EditarPerfilScreen({super.key});

  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen> {
  final _formDados = GlobalKey<FormState>();
  final _formSenha = GlobalKey<FormState>();

  late final TextEditingController _nome;
  late final TextEditingController _telefone;
  final _senhaAtual = TextEditingController();
  final _novaSenha = TextEditingController();
  final _confirmarSenha = TextEditingController();

  bool _salvandoDados = false;
  bool _salvandoSenha = false;
  String? _erroDados;
  String? _erroSenha;

  @override
  void initState() {
    super.initState();
    final usuario = context.read<SessaoProvider>().usuario;
    _nome = TextEditingController(text: usuario?.nome ?? '');
    _telefone = TextEditingController(text: usuario?.telefone ?? '');
  }

  @override
  void dispose() {
    for (final c in [
      _nome,
      _telefone,
      _senhaAtual,
      _novaSenha,
      _confirmarSenha,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvarDados() async {
    if (!_formDados.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final mensageiro = ScaffoldMessenger.of(context);

    setState(() {
      _salvandoDados = true;
      _erroDados = null;
    });
    try {
      await context.read<SessaoProvider>().atualizarPerfil(
        nome: _nome.text,
        telefone: _telefone.text,
      );
      if (!mounted) return;
      mensageiro.showSnackBar(
        const SnackBar(content: Text('Dados atualizados.')),
      );
      context.pop();
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _erroDados = e.mensagem);
    } finally {
      if (mounted) setState(() => _salvandoDados = false);
    }
  }

  Future<void> _alterarSenha() async {
    if (!_formSenha.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final mensageiro = ScaffoldMessenger.of(context);

    setState(() {
      _salvandoSenha = true;
      _erroSenha = null;
    });
    try {
      await context.read<SessaoProvider>().alterarSenha(
        senhaAtual: _senhaAtual.text,
        novaSenha: _novaSenha.text,
      );
      if (!mounted) return;
      for (final c in [_senhaAtual, _novaSenha, _confirmarSenha]) {
        c.clear();
      }
      mensageiro.showSnackBar(const SnackBar(content: Text('Senha alterada.')));
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _erroSenha = e.mensagem);
    } finally {
      if (mounted) setState(() => _salvandoSenha = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<SessaoProvider>().usuario?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.tela,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---------- Dados pessoais ----------
              Text('SEUS DADOS', style: AppTextStyles.rotulo),
              const SizedBox(height: AppSpacing.sm),
              Form(
                key: _formDados,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LocusTextField(
                      label: 'Nome completo',
                      dica: 'Maria da Silva',
                      controller: _nome,
                      acaoTeclado: TextInputAction.next,
                      validator: Validadores.nome,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LocusTextField(
                      label: 'Telefone (WhatsApp)',
                      dica: '(81) 99999-9999',
                      controller: _telefone,
                      tipoTeclado: TextInputType.phone,
                      acaoTeclado: TextInputAction.done,
                      validator: Validadores.telefone,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // E-mail só para leitura: é o login da conta.
                    LocusCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mail_outline,
                            color: AppColors.textoSecundario,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('E-MAIL', style: AppTextStyles.rotulo),
                                Text(email, style: AppTextStyles.corpo),
                                Text(
                                  'O e-mail é o seu login e não pode ser '
                                  'alterado.',
                                  style: AppTextStyles.legenda,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_erroDados != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      MensagemErro(_erroDados!),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    LocusButton(
                      label: 'Salvar alterações',
                      carregando: _salvandoDados,
                      onPressed: _salvarDados,
                    ),
                  ],
                ),
              ),

              // ---------- Senha ----------
              const SizedBox(height: AppSpacing.xl),
              Text('ALTERAR SENHA', style: AppTextStyles.rotulo),
              const SizedBox(height: AppSpacing.sm),
              Form(
                key: _formSenha,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LocusTextField(
                      label: 'Senha atual',
                      controller: _senhaAtual,
                      senha: true,
                      acaoTeclado: TextInputAction.next,
                      validator: (v) =>
                          Validadores.obrigatorio(v, 'A senha atual'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LocusTextField(
                      label: 'Nova senha',
                      controller: _novaSenha,
                      senha: true,
                      acaoTeclado: TextInputAction.next,
                      validator: Validadores.senha,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LocusTextField(
                      label: 'Confirmar nova senha',
                      controller: _confirmarSenha,
                      senha: true,
                      acaoTeclado: TextInputAction.done,
                      validator: (v) => v != _novaSenha.text
                          ? 'As senhas não conferem.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Mínimo de 8 caracteres, com letra maiúscula, letra '
                      'minúscula e número.',
                      style: AppTextStyles.legenda,
                    ),
                    if (_erroSenha != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      MensagemErro(_erroSenha!),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    LocusButton(
                      label: 'Alterar senha',
                      carregando: _salvandoSenha,
                      onPressed: _alterarSenha,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
