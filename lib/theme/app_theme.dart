import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// Tema único do app (escuro).
///
/// Aqui configuramos a aparência PADRÃO dos componentes do Flutter
/// (botões, campos, barra de navegação...). Assim as telas só usam
/// os widgets e o visual já sai certo, sem repetir cor e fonte.
class AppTheme {
  AppTheme._();

  static ThemeData get escuro {
    final textTheme = TextTheme(
      headlineMedium: AppTextStyles.tituloGrande,
      titleLarge: AppTextStyles.titulo,
      titleMedium: AppTextStyles.subtitulo,
      bodyLarge: AppTextStyles.campo,
      bodyMedium: AppTextStyles.corpo,
      bodySmall: AppTextStyles.legenda,
      labelLarge: AppTextStyles.botao,
      labelSmall: AppTextStyles.rotulo,
    );

    const botaoShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.fundo,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.verde,
        onPrimary: AppColors.textoSobreVerde,
        secondary: AppColors.verde,
        onSecondary: AppColors.textoSobreVerde,
        tertiary: AppColors.info,
        surface: AppColors.fundo,
        onSurface: AppColors.texto,
        surfaceContainerHighest: AppColors.superficie,
        error: AppColors.erro,
        onError: AppColors.textoSobreVerde,
        outline: AppColors.borda,
      ),
      textTheme: textTheme,

      appBarTheme: AppBarThemeData(
        backgroundColor: AppColors.fundo,
        foregroundColor: AppColors.texto,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyles.titulo,
      ),

      // Botão primário: fundo verde, texto escuro; pressionado escurece.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((estados) {
            if (estados.contains(WidgetState.disabled)) {
              return AppColors.verde.withAlpha(90);
            }
            if (estados.contains(WidgetState.pressed)) {
              return AppColors.verdePressionado;
            }
            return AppColors.verde;
          }),
          foregroundColor: const WidgetStatePropertyAll(
            AppColors.textoSobreVerde,
          ),
          // Sem "onda" por cima: o escurecimento já indica o toque.
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          ),
          shape: const WidgetStatePropertyAll(botaoShape),
          textStyle: WidgetStatePropertyAll(AppTextStyles.botao),
        ),
      ),

      // Botão secundário (ghost): transparente, borda e texto verdes.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((estados) {
            return estados.contains(WidgetState.disabled)
                ? AppColors.textoDesabilitado
                : AppColors.verde;
          }),
          side: WidgetStateProperty.resolveWith((estados) {
            final cor = estados.contains(WidgetState.disabled)
                ? AppColors.textoDesabilitado
                : AppColors.verde;
            return BorderSide(color: cor, width: 1.5);
          }),
          overlayColor: const WidgetStatePropertyAll(AppColors.verdeSuave),
          minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          ),
          shape: const WidgetStatePropertyAll(botaoShape),
          textStyle: WidgetStatePropertyAll(AppTextStyles.botao),
        ),
      ),

      // Links simples ("Criar conta", "Ver todos"...).
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.verde,
          textStyle: AppTextStyles.corpoForte,
        ),
      ),

      // Campo de texto: só a linha inferior. Foco = verde, erro = vermelho
      // com fundo levemente destacado.
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: WidgetStateColor.resolveWith((estados) {
          return estados.contains(WidgetState.error)
              ? AppColors.erroSuave
              : Colors.transparent;
        }),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.sm,
        ),
        hintStyle: AppTextStyles.campo.copyWith(
          color: AppColors.textoDesabilitado,
        ),
        errorStyle: AppTextStyles.legenda.copyWith(color: AppColors.erro),
        errorMaxLines: 2,
        iconColor: AppColors.textoSecundario,
        prefixIconColor: _corIconeCampo,
        suffixIconColor: _corIconeCampo,
        border: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.linhaCampo),
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.linhaCampo),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.verde, width: 2),
        ),
        errorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.erro),
        ),
        focusedErrorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.erro, width: 2),
        ),
        disabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.borda),
        ),
      ),

      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.verde,
        selectionColor: AppColors.verdeSuave,
        selectionHandleColor: AppColors.verde,
      ),

      // Abas inferiores (Início, Serviços, Agendamentos, Perfil...).
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.superficie,
        indicatorColor: AppColors.verdeSuave,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith((estados) {
          return IconThemeData(
            color: estados.contains(WidgetState.selected)
                ? AppColors.verde
                : AppColors.textoSecundario,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((estados) {
          return AppTextStyles.filtro.copyWith(
            color: estados.contains(WidgetState.selected)
                ? AppColors.verde
                : AppColors.textoSecundario,
          );
        }),
      ),

      // Interruptor liga/desliga (ex.: abrir/fechar horário).
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((estados) {
          if (estados.contains(WidgetState.disabled)) {
            return AppColors.textoDesabilitado;
          }
          return estados.contains(WidgetState.selected)
              ? AppColors.textoSobreVerde
              : AppColors.textoSecundario;
        }),
        trackColor: WidgetStateProperty.resolveWith((estados) {
          if (estados.contains(WidgetState.disabled)) return AppColors.borda;
          return estados.contains(WidgetState.selected)
              ? AppColors.verde
              : AppColors.superficieAlta;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(AppColors.borda),
      ),

      // Sub-abas no topo das telas (ex.: Próximos / Anteriores).
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.verde,
        unselectedLabelColor: AppColors.textoSecundario,
        indicatorColor: AppColors.verde,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: AppColors.borda,
        labelStyle: AppTextStyles.corpoForte,
        unselectedLabelStyle: AppTextStyles.corpo,
        overlayColor: const WidgetStatePropertyAll(AppColors.verdeSuave),
      ),

      cardTheme: const CardThemeData(
        color: AppColors.superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.borda,
        thickness: 1,
        space: AppSpacing.lg,
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.verde,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.superficieAlta,
        contentTextStyle: AppTextStyles.corpo,
        actionTextColor: AppColors.verde,
        behavior: SnackBarBehavior.floating,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.superficie,
        titleTextStyle: AppTextStyles.subtitulo,
        contentTextStyle: AppTextStyles.corpo,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
          side: BorderSide(color: AppColors.borda),
        ),
      ),
    );
  }

  /// Ícones dentro dos campos acompanham o estado (foco/erro).
  static final WidgetStateColor _corIconeCampo = WidgetStateColor.resolveWith((
    estados,
  ) {
    if (estados.contains(WidgetState.error)) return AppColors.erro;
    if (estados.contains(WidgetState.focused)) return AppColors.verde;
    return AppColors.textoSecundario;
  });
}
