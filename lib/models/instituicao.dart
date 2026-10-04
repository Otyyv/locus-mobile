/// Tabela `instituicao`. No MVP existe apenas a UNIT-PE.
class Instituicao {
  const Instituicao({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.telefone,
    required this.email,
    required this.site,
  });

  final int id;
  final String nome;
  final String endereco;
  final String telefone;
  final String email;
  final String site;

  factory Instituicao.fromJson(Map<String, dynamic> json) => Instituicao(
        id: json['id_instituicao'] as int,
        nome: json['nome'] as String,
        endereco: json['endereco'] as String,
        telefone: json['telefone'] as String,
        email: json['email'] as String,
        site: json['site'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id_instituicao': id,
        'nome': nome,
        'endereco': endereco,
        'telefone': telefone,
        'email': email,
        'site': site,
      };
}
