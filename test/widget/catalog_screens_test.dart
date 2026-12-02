// Testes de widget do catálogo wger (serviço externo): busca com estados de
// carregando / sucesso / vazio / erro, e a tela de detalhes.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:treinolog/screens/catalog_exercise_detail_screen.dart';
import 'package:treinolog/screens/exercise_catalog_screen.dart';
import 'package:treinolog/services/wger_service.dart';

import '../helpers/app_de_teste.dart';
import '../helpers/wger_fixtures.dart';

void main() {
  late AppDeTeste app;

  setUp(() async {
    app = AppDeTeste();
    await app.preparar(sincronizar: false);
  });

  Future<void> buscar(WidgetTester tester, String termo) async {
    await tester.enterText(find.byType(TextField), termo);
    await tester.pump(const Duration(milliseconds: 700)); // espera o debounce
    await tester.pumpAndSettle();
  }

  testWidgets('busca e lista resultados; termo curto não consulta', (tester) async {
    var chamadas = 0;
    WgerService.client = MockClient((_) async {
      chamadas++;
      return jsonResponse({'results': [exercicioWger(), exercicioWger(id: 2, comPortugues: false)]});
    });
    await app.abrir(tester, const ExerciseCatalogScreen());

    await buscar(tester, 'su');
    expect(chamadas, 0);
    expect(find.textContaining('Digite pelo menos 3 letras'), findsOneWidget);

    await buscar(tester, 'supino');
    expect(chamadas, 1);
    expect(find.text('2 resultado(s) do catálogo wger'), findsOneWidget);
    expect(find.text('Supino reto'), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);

    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Digite pelo menos 3 letras'), findsOneWidget);
  });

  testWidgets('busca sem resultados mostra dica', (tester) async {
    WgerService.client = MockClient((_) async => jsonResponse({'results': <Object>[]}));
    await app.abrir(tester, const ExerciseCatalogScreen());

    await buscar(tester, 'xyzxyz');
    expect(find.textContaining('Nenhum exercício encontrado para "xyzxyz"'), findsOneWidget);
  });

  testWidgets('erro de rede mostra mensagem e permite tentar novamente', (tester) async {
    var falhar = true;
    WgerService.client = MockClient((_) async {
      if (falhar) throw http.ClientException('sem rede');
      return jsonResponse({'results': [exercicioWger()]});
    });
    await app.abrir(tester, const ExerciseCatalogScreen());

    await buscar(tester, 'supino');
    expect(find.textContaining('Verifique sua conexão'), findsOneWidget);

    falhar = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Supino reto'), findsOneWidget);
  });

  testWidgets('abre os detalhes a partir da lista', (tester) async {
    WgerService.client = MockClient((req) async => req.url.path.endsWith('/73/')
        ? jsonResponse(exercicioWger())
        : jsonResponse({'results': [exercicioWger()]}));
    await app.abrir(tester, const ExerciseCatalogScreen(termoInicial: 'supino'));

    await tester.tap(find.text('Supino reto'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogExerciseDetailScreen), findsOneWidget);
    expect(find.text('Músculos principais'), findsOneWidget);
    expect(find.text('Peitoral'), findsOneWidget);
    expect(find.text('Equipamentos'), findsOneWidget);
    expect(find.text('Deite no banco & empurre a barra.'), findsOneWidget);
    expect(find.text('Usar no treino'), findsNothing); // só no modo seleção
  });

  testWidgets('detalhes: exercício inexistente e nova tentativa', (tester) async {
    var status = 404;
    WgerService.client = MockClient((_) async =>
        status == 404 ? jsonResponse({'detail': 'Not found.'}, 404) : jsonResponse(exercicioWger(comImagem: false)));
    await app.abrir(tester, const CatalogExerciseDetailScreen(exerciseId: 73));

    expect(find.text('Exercício não encontrado no catálogo.'), findsOneWidget);
    expect(find.text('Exercício do catálogo'), findsOneWidget);

    status = 200;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Como executar'), findsOneWidget);
  });
}
