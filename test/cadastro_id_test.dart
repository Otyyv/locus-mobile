import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/repositories/mock/mock_auth_repository.dart';

// Com o Supabase, o id de quem se cadastra pelo app vai para o banco
// compartilhado. Dois celulares não podem dar o mesmo id a pessoas
// diferentes.

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
    MockDatabase.atraso = Duration.zero;
  });

  Future<int> cadastrarNumCelularNovo(String email) async {
    final auth = MockAuthRepository(criarDadosDeExemplo());
    final usuario = await auth.cadastrar(
      nome: 'Pessoa Nova',
      email: email,
      telefone: '81999990000',
      senha: 'Senha@123',
      tipoUsuario: TipoUsuario.comunidadeExterna,
    );
    return usuario.id;
  }

  test('dois celulares não dão o mesmo id a pessoas diferentes', () async {
    final a = await cadastrarNumCelularNovo('ana@exemplo.com');
    final b = await cadastrarNumCelularNovo('bia@exemplo.com');
    expect(a, isNot(b));
  });

  test('id longe dos dados de exemplo e dos perfis do Google', () async {
    final id = await cadastrarNumCelularNovo('caio@exemplo.com');
    expect(id, greaterThanOrEqualTo(MockDatabase.primeiroIdCadastro));
    expect(id, lessThan(MockDatabase.ultimoIdCadastro));
    // Cabe no int do Postgres (32 bits).
    expect(id, lessThan(2147483647));
  });
}
