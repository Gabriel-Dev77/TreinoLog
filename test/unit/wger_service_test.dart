// Testes da integração com o serviço externo wger (Etapa 6).
// As respostas da API são simuladas com MockClient, então os testes
// rodam sem internet. Rodar com: flutter test



import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:treinolog/models/catalog_exercise.dart';
import 'package:treinolog/services/wger_service.dart';

import '../helpers/wger_fixtures.dart';

void main() {
  group('CatalogExercise.fromWger', () {
    test('prefere o nome em português e traduz categoria, músculos e equipamentos', () {
      final ex = CatalogExercise.fromWger(exercicioWger());

      expect(ex.id, 73);
      expect(ex.nome, 'Supino reto');
      expect(ex.nomeIngles, 'Bench Press');
      expect(ex.categoria, 'Peito');
      expect(ex.musculos, ['Peitoral']);
      // Sem name_en, usa o nome em latim.
      expect(ex.musculosSecundarios, ['Tríceps', 'Anterior deltoid']);
      expect(ex.equipamentos, ['Barra', 'Banco']);
      expect(ex.descricao, 'Deite no banco & empurre a barra.');
      expect(ex.miniaturaUrl, endsWith('bench.small.png'));
    });

    test('usa o inglês quando não há tradução em português', () {
      final ex = CatalogExercise.fromWger(exercicioWger(comPortugues: false));
      expect(ex.nome, 'Bench Press');
      expect(ex.nomeIngles, isNull);
    });

    test('aceita exercício sem imagem', () {
      final ex = CatalogExercise.fromWger(exercicioWger(comImagem: false));
      expect(ex.imagemUrl, isNull);
      expect(ex.miniaturaUrl, isNull);
    });

    test('converte a descrição HTML em texto com lista', () {
      expect(
        CatalogExercise.limparHtml('<p>Lie on the bench.</p><ul><li>Lower</li><li>Push</li></ul>'),
        'Lie on the bench.\n\n• Lower\n\n• Push',
      );
    });

    test('rejeita item sem nome', () {
      expect(
        () => CatalogExercise.fromWger({'id': 1, 'translations': []}),
        throwsFormatException,
      );
    });
  });

  group('WgerService.buscarExercicios', () {
    test('SUCESSO: monta a URL de busca e devolve os exercícios', () async {
      late Uri chamada;
      WgerService.client = MockClient((req) async {
        chamada = req.url;
        return jsonResponse({
          'count': 1,
          'next': null,
          'previous': null,
          'results': [exercicioWger()],
        });
      });

      final lista = await WgerService.buscarExercicios('  supino ');

      expect(chamada.path, endsWith('/exerciseinfo/'));
      expect(chamada.queryParameters['name__search'], 'supino');
      expect(chamada.queryParameters['language__code'], 'pt,en');
      expect(chamada.queryParameters['limit'], '20');
      expect(lista.single.nome, 'Supino reto');
    });

    test('AUSÊNCIA DE DADOS: resposta sem resultados vira lista vazia', () async {
      WgerService.client = MockClient(
        (_) async => jsonResponse({'count': 0, 'next': null, 'previous': null, 'results': []}),
      );
      expect(await WgerService.buscarExercicios('xyzxyz'), isEmpty);
    });

    test('ignora itens incompletos sem derrubar a busca', () async {
      WgerService.client = MockClient(
        (_) async => jsonResponse({
          'results': [
            {'id': 1, 'translations': []},
            exercicioWger(id: 2),
          ],
        }),
      );
      final lista = await WgerService.buscarExercicios('supino');
      expect(lista.map((e) => e.id), [2]);
    });

    test('ERRO: status HTTP de erro vira WgerException', () async {
      WgerService.client = MockClient((_) async => http.Response('erro', 503));
      expect(
        () => WgerService.buscarExercicios('supino'),
        throwsA(isA<WgerException>().having((e) => e.status, 'status', 503)),
      );
    });

    test('ERRO: falha de rede vira WgerException com mensagem amigável', () async {
      WgerService.client = MockClient((_) async => throw http.ClientException('sem rede'));
      expect(
        () => WgerService.buscarExercicios('supino'),
        throwsA(isA<WgerException>()
            .having((e) => e.mensagem, 'mensagem', contains('internet'))),
      );
    });

    test('ERRO: corpo que não é JSON vira WgerException', () async {
      WgerService.client = MockClient((_) async => http.Response('<html>', 200));
      expect(() => WgerService.buscarExercicios('supino'), throwsA(isA<WgerException>()));
    });
  });

  group('WgerService.buscarPorId', () {
    test('SUCESSO: consulta /exerciseinfo/<id>/', () async {
      late Uri chamada;
      WgerService.client = MockClient((req) async {
        chamada = req.url;
        return jsonResponse(exercicioWger(id: 91));
      });

      final ex = await WgerService.buscarPorId(91);
      expect(chamada.path, endsWith('/exerciseinfo/91/'));
      expect(ex.id, 91);
    });

    test('ERRO: 404 informa que o exercício não existe', () async {
      WgerService.client = MockClient((_) async => jsonResponse({'detail': 'Not found.'}, 404));
      expect(
        () => WgerService.buscarPorId(999999),
        throwsA(isA<WgerException>().having((e) => e.status, 'status', 404)),
      );
    });
  });
}
