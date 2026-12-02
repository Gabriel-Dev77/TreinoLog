// Testes de widget da tela Novo Treino: validação do formulário, montagem
// da lista de exercícios, envio ao servidor e escolha pelo catálogo wger.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'package:treinolog/screens/new_workout_screen.dart';
import 'package:treinolog/services/wger_service.dart';

import '../helpers/app_de_teste.dart';
import '../helpers/wger_fixtures.dart';

void main() {
  late AppDeTeste app;

  setUp(() => app = AppDeTeste());

  Future<void> preencher(WidgetTester tester, {String nome = 'Supino', String carga = '60'}) async {
    await tester.enterText(find.widgetWithText(TextFormField, 'Nome do exercício'), nome);
    await tester.enterText(find.widgetWithText(TextFormField, 'Séries'), '4');
    await tester.enterText(find.widgetWithText(TextFormField, 'Repetições'), '10');
    await tester.enterText(find.widgetWithText(TextFormField, 'Carga (kg)'), carga);
  }

  Future<void> tocar(WidgetTester tester, IconData icone) async {
    await tester.tap(find.byIcon(icone));
    await tester.pumpAndSettle();
  }

  testWidgets('não salva treino vazio', (tester) async {
    await app.preparar();
    await app.abrir(tester, const NewWorkoutScreen());

    await tocar(tester, Icons.save);
    expect(find.text('Adicione pelo menos um exercício antes de salvar'), findsOneWidget);
    expect(app.servidor.treinos, isEmpty);
  });

  testWidgets('mostra erros de validação nos campos', (tester) async {
    await app.preparar();
    await app.abrir(tester, const NewWorkoutScreen());

    await tocar(tester, Icons.add);
    expect(find.text('Corrija os campos destacados em vermelho'), findsOneWidget);
    expect(find.text('Informe o nome do exercício'), findsOneWidget);
    expect(find.text('Exercícios do treino (0)'), findsOneWidget);
  });

  testWidgets('adiciona, remove e salva exercícios no servidor', (tester) async {
    await app.preparar();
    await app.abrir(tester, const NewWorkoutScreen());

    await preencher(tester);
    await tocar(tester, Icons.add);
    expect(find.text('Exercícios do treino (1)'), findsOneWidget);
    expect(find.text('"Supino" adicionado ao treino'), findsOneWidget);

    await tester.tap(find.byTooltip('Remover exercício'));
    await tester.pumpAndSettle();
    expect(find.text('Exercícios do treino (0)'), findsOneWidget);

    await preencher(tester, nome: 'Agachamento', carga: '80,5');
    await tocar(tester, Icons.add);
    await tocar(tester, Icons.save);

    expect(find.text('Treino salvo com sucesso! Veja no Histórico.'), findsOneWidget);
    expect(find.text('Exercícios do treino (0)'), findsOneWidget);
    final salvo = app.servidor.treinos.single['exercicios'] as List<dynamic>;
    expect((salvo.single as Map<String, dynamic>)['carga'], 80.5);
    expect(app.workouts.workouts, hasLength(1));
  });

  testWidgets('falha no servidor: avisa e mantém os exercícios na tela', (tester) async {
    await app.preparar();
    await app.abrir(tester, const NewWorkoutScreen());

    await preencher(tester);
    await tocar(tester, Icons.add);
    app.servidor.statusErro = 500;
    await tocar(tester, Icons.save);

    expect(find.text('Falha simulada'), findsOneWidget);
    expect(find.text('Exercícios do treino (1)'), findsOneWidget);
  });

  testWidgets('escolhe o exercício no catálogo wger e salva o vínculo', (tester) async {
    WgerService.client = MockClient((req) async => req.url.path.endsWith('/73/')
        ? jsonResponse(exercicioWger())
        : jsonResponse({'results': [exercicioWger()]}));
    await app.preparar();
    await app.abrir(tester, const NewWorkoutScreen());

    await tester.enterText(find.widgetWithText(TextFormField, 'Nome do exercício'), 'supino');
    await tester.tap(find.byTooltip('Buscar no catálogo de exercícios'));
    await tester.pumpAndSettle();
    expect(find.text('Escolher exercício'), findsOneWidget);

    // Abre os detalhes e usa no treino.
    await tester.tap(find.text('Supino reto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usar no treino'));
    await tester.pumpAndSettle();

    expect(find.text('Catálogo: Supino reto'), findsOneWidget);
    expect(find.text('"Supino reto" selecionado do catálogo'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Séries'), '4');
    await tester.enterText(find.widgetWithText(TextFormField, 'Repetições'), '10');
    await tester.enterText(find.widgetWithText(TextFormField, 'Carga (kg)'), '60');
    await tocar(tester, Icons.add);
    await tocar(tester, Icons.save);

    final ex = (app.servidor.treinos.single['exercicios'] as List<dynamic>).single
        as Map<String, dynamic>;
    expect(ex['wgerId'], 73);
  });

  testWidgets('remove o vínculo com o catálogo pelo chip', (tester) async {
    WgerService.client = MockClient((_) async => jsonResponse({'results': [exercicioWger()]}));
    await app.preparar();
    await app.abrir(tester, const NewWorkoutScreen());

    await tester.enterText(find.widgetWithText(TextFormField, 'Nome do exercício'), 'supino');
    await tester.tap(find.byTooltip('Buscar no catálogo de exercícios'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Usar Supino reto no treino'));
    await tester.pumpAndSettle();
    expect(find.text('Catálogo: Supino reto'), findsOneWidget);

    await tester.tap(find.byTooltip('Remover vínculo com o catálogo'));
    await tester.pumpAndSettle();
    expect(find.text('Catálogo: Supino reto'), findsNothing);
  });
}
