/// Busca de texto da aba "Serviços" (Parte 2).
///
/// São funções puras: recebem texto e devolvem o resultado, sem saber se
/// os dados vieram do mock ou da API. Assim elas continuam valendo quando
/// o HttpServicoRepository for ligado, e podem ser testadas sem abrir o app.
library;

const _comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
const _semAcento = 'aaaaaeeeeiiiiooooouuuucn';

/// Deixa o texto pronto para comparar: minúsculo, sem acento e sem
/// espaços sobrando. Ex.: "  Estética   FACIAL " -> "estetica facial".
String normalizarBusca(String texto) {
  final minusculo = texto.toLowerCase().trim();
  final buffer = StringBuffer();
  for (final letra in minusculo.split('')) {
    final i = _comAcento.indexOf(letra);
    buffer.write(i == -1 ? letra : _semAcento[i]);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
}

/// Separa a busca em palavras. Ex.: "fisio  adulto" -> ["fisio", "adulto"].
List<String> palavrasDaBusca(String busca) {
  final normal = normalizarBusca(busca);
  if (normal.isEmpty) return const [];
  return normal.split(' ');
}

/// `true` se TODAS as palavras da busca aparecem no texto, em qualquer
/// ordem e ignorando acentos e maiúsculas. Busca vazia aceita tudo.
bool correspondeBusca(String texto, String busca) {
  final palavras = palavrasDaBusca(busca);
  if (palavras.isEmpty) return true;
  final alvo = normalizarBusca(texto);
  return palavras.every(alvo.contains);
}
