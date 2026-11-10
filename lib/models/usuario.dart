import 'enums.dart';

/// Tabela `usuario`. A senha NÃO fica no modelo: ela só é enviada no
/// login/cadastro e nunca volta da API.
class Usuario {
  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.tipoUsuario,
  });

  final int id;
  final String nome;
  final String email;
  final String telefone;
  final TipoUsuario tipoUsuario;

  /// Primeiro nome, para saudações ("Olá, Maria").
  String get primeiroNome => nome.split(' ').first;

  /// Cópia com nome e/ou telefone alterados (editar perfil).
  /// O id, o e-mail (login) e o tipo de usuário não mudam por aqui.
  Usuario copyWith({String? nome, String? telefone}) => Usuario(
    id: id,
    nome: nome ?? this.nome,
    email: email,
    telefone: telefone ?? this.telefone,
    tipoUsuario: tipoUsuario,
  );

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: json['id_usuario'] as int,
    nome: json['nome'] as String,
    email: json['email'] as String,
    telefone: json['telefone'] as String,
    tipoUsuario: TipoUsuario.fromJson(json['tipo_usuario'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id_usuario': id,
    'nome': nome,
    'email': email,
    'telefone': telefone,
    'tipo_usuario': tipoUsuario.json,
  };
}
