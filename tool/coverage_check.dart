// Etapa 8: confere a cobertura de testes do app.
//
// Uso (depois de `flutter test --coverage`):
//   dart run tool/coverage_check.dart [minimo=70]
//
// Lê coverage/lcov.info, imprime a cobertura por arquivo e falha (código 1)
// se o total ficar abaixo do mínimo. Arquivos de lib/ que nenhum teste
// carregou também fazem o script falhar, para a porcentagem não ficar
// "inflada" por arquivos esquecidos fora da conta.
import 'dart:io';

void main(List<String> args) {
  final minimo = args.isEmpty ? 70.0 : double.parse(args.first);
  final lcov = File('coverage/lcov.info');
  if (!lcov.existsSync()) {
    stderr.writeln('coverage/lcov.info não encontrado. Rode antes: flutter test --coverage');
    exit(1);
  }

  final cobertura = <String, (int, int)>{}; // arquivo -> (linhas cobertas, linhas totais)
  String? atual;
  var lh = 0, lf = 0;
  for (final linha in lcov.readAsLinesSync()) {
    if (linha.startsWith('SF:')) atual = linha.substring(3).replaceAll(r'\', '/');
    if (linha.startsWith('LH:')) lh = int.parse(linha.substring(3));
    if (linha.startsWith('LF:')) lf = int.parse(linha.substring(3));
    if (linha == 'end_of_record' && atual != null) cobertura[atual] = (lh, lf);
  }

  final arquivosLib = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => f.path.replaceAll(r'\', '/'))
      .where((p) => p.endsWith('.dart'))
      .toList()
    ..sort();
  final semTeste = arquivosLib.where((p) => !cobertura.keys.any((k) => k.endsWith(p))).toList();

  var cobertas = 0, total = 0;
  for (final MapEntry(key: arquivo, value: (h, f)) in cobertura.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key))) {
    cobertas += h;
    total += f;
    stdout.writeln('${_pct(h, f).padLeft(6)}  ${'$h/$f'.padLeft(9)}  $arquivo');
  }
  final pct = total == 0 ? 0.0 : 100 * cobertas / total;
  stdout.writeln('\nTOTAL: ${pct.toStringAsFixed(1)}% ($cobertas de $total linhas) — mínimo: $minimo%');

  if (semTeste.isNotEmpty) {
    stderr.writeln('Arquivos de lib/ que nenhum teste carregou:\n  ${semTeste.join('\n  ')}');
    exit(1);
  }
  if (pct < minimo) {
    stderr.writeln('Cobertura abaixo do mínimo.');
    exit(1);
  }
}

String _pct(int h, int f) => f == 0 ? '-' : '${(100 * h / f).toStringAsFixed(1)}%';
