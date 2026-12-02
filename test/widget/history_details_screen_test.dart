// Testes de widget do Histórico e dos Detalhes do treino: listar, excluir,
// editar exercício, ver no catálogo e compartilhar.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'package:treinolog/screens/catalog_exercise_detail_screen.dart';
import 'package:treinolog/screens/history_screen.dart';
import 'package:treinolog/screens/workout_details_screen.dart';
import 'package:treinolog/services/wger_service.dart';

import '../helpers/app_de_teste.dart';
import '../helpers/wger_fixtures.dart';

void main() {
  late AppDeTeste app;
  late String treinoId;

  setUp(() {
    app = AppDeTeste();
    treinoId = app.servidor.semear(data: DateTime(2026, 12, 1, 18), exercicios: [
      {'nome': 'Supino', 'series': 4, 'repeticoes': 10, 'carga': 60, 'wgerId': 73},
    ]);
  });

  Future<void> confirmarExclusao(WidgetTester tester, String botao) async {
    await tester.tap(find.byTooltip('Excluir treino').first);
    await tester.pumpAndSettle();
    expect(find.text('Excluir treino?'), findsOneWidget);
    await tester.tap(find.text(botao));
    await tester.pumpAndSettle();
  }

  group('Histórico', () {
    testWidgets('lista os treinos com data formatada', (tester) async {
      await app.preparar();
      await app.abrir(tester, const HistoryScreen());

      expect(find.text('01/12/2026 às 18:00'), findsOneWidget);
      expect(find.text('Supino'), findsOneWidget);
    });

    testWidgets('lista vazia mostra orientação', (tester) async {
      app.servidor.treinos.clear();
      await app.preparar();
      await app.abrir(tester, const HistoryScreen());

      expect(find.textContaining('Nenhum treino registrado ainda.'), findsOneWidget);
    });

    testWidgets('cancelar mantém; confirmar exclui o treino', (tester) async {
      await app.preparar();
      await app.abrir(tester, const HistoryScreen());

      await confirmarExclusao(tester, 'Cancelar');
      expect(app.servidor.treinos, hasLength(1));

      await confirmarExclusao(tester, 'Excluir');
      expect(find.text('Treino excluído'), findsOneWidget);
      expect(app.servidor.treinos, isEmpty);
    });

    testWidgets('erro ao carregar sem cache: mensagem e tentar novamente', (tester) async {
      app.servidor.statusErro = 500;
      await app.preparar(sincronizar: false);
      await app.abrir(tester, const HistoryScreen());

      expect(find.textContaining('Não foi possível carregar os treinos.'), findsOneWidget);

      app.servidor.statusErro = null;
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();
      expect(find.text('Supino'), findsOneWidget);
    });

    testWidgets('botão atualizar com erro avisa o usuário', (tester) async {
      await app.preparar();
      await app.abrir(tester, const HistoryScreen());

      app.servidor.statusErro = 500;
      await tester.tap(find.byTooltip('Atualizar lista'));
      await tester.pumpAndSettle();
      expect(find.text('Falha simulada'), findsOneWidget);

      app.servidor.statusErro = null;
      await tester.tap(find.byTooltip('Atualizar lista'));
      await tester.pumpAndSettle();
      expect(find.text('Supino'), findsOneWidget);
    });

    testWidgets('falha ao excluir mostra o erro', (tester) async {
      await app.preparar();
      await app.abrir(tester, const HistoryScreen());

      app.servidor.statusErro = 500;
      await confirmarExclusao(tester, 'Excluir');
      expect(find.text('Falha simulada'), findsOneWidget);
      expect(find.text('Supino'), findsOneWidget);
    });

    testWidgets('abre os detalhes e exclui por lá', (tester) async {
      await app.preparar();
      await app.abrir(tester, const HistoryScreen());

      await tester.tap(find.text('01/12/2026 às 18:00'));
      await tester.pumpAndSettle();
      expect(find.text('Detalhes do Treino'), findsOneWidget);

      await confirmarExclusao(tester, 'Excluir');
      expect(find.text('Detalhes do Treino'), findsNothing); // voltou ao Histórico
      expect(find.textContaining('Nenhum treino registrado ainda.'), findsOneWidget);
    });
  });

  group('Detalhes do treino', () {
    testWidgets('treino inexistente', (tester) async {
      await app.preparar();
      await app.abrir(tester, const WorkoutDetailsScreen(workoutId: 'nao-existe'));
      expect(find.text('Este treino não existe mais.'), findsOneWidget);
    });

    testWidgets('edita o exercício e envia ao servidor', (tester) async {
      await app.preparar();
      await app.abrir(tester, WorkoutDetailsScreen(workoutId: treinoId));
      expect(find.textContaining('1 exercício(s) registrado(s)'), findsOneWidget);

      await tester.tap(find.byTooltip('Editar exercício'));
      await tester.pumpAndSettle();
      expect(find.text('Vinculado ao catálogo'), findsOneWidget);

      // Nome vazio não fecha o diálogo.
      await tester.enterText(find.widgetWithText(TextFormField, 'Nome'), '');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Editar exercício'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Nome'), 'Supino reto');
      await tester.enterText(find.widgetWithText(TextFormField, 'Carga (kg)'), '70');
      await tester.tap(find.byTooltip('Remover vínculo com o catálogo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.text('Exercício atualizado'), findsOneWidget);
      expect(find.textContaining('70.0 kg'), findsOneWidget);
      final ex = app.workouts.findById(treinoId)!.exercicios.single;
      expect(ex.nome, 'Supino reto');
      expect(ex.wgerId, isNull);
    });

    testWidgets('cancelar a edição não altera nada', (tester) async {
      await app.preparar();
      await app.abrir(tester, WorkoutDetailsScreen(workoutId: treinoId));

      await tester.tap(find.text('Supino'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(app.servidor.requisicoes.where((r) => r.method == 'PUT'), isEmpty);
    });

    testWidgets('falha ao salvar a edição mostra o erro', (tester) async {
      await app.preparar();
      await app.abrir(tester, WorkoutDetailsScreen(workoutId: treinoId));

      app.servidor.statusErro = 500;
      await tester.tap(find.byTooltip('Editar exercício'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Falha simulada'), findsOneWidget);
    });

    testWidgets('falha ao excluir mantém a tela', (tester) async {
      await app.preparar();
      await app.abrir(tester, WorkoutDetailsScreen(workoutId: treinoId));

      app.servidor.statusErro = 500;
      await confirmarExclusao(tester, 'Excluir');
      expect(find.text('Falha simulada'), findsOneWidget);
      expect(find.text('Detalhes do Treino'), findsOneWidget);
    });

    testWidgets('abre o exercício vinculado no catálogo', (tester) async {
      WgerService.client = MockClient((_) async => jsonResponse(exercicioWger()));
      await app.preparar();
      await app.abrir(tester, WorkoutDetailsScreen(workoutId: treinoId));

      await tester.tap(find.byTooltip('Ver Supino no catálogo'));
      await tester.pumpAndSettle();
      expect(find.byType(CatalogExerciseDetailScreen), findsOneWidget);
      expect(find.text('Supino reto'), findsOneWidget);
    });

    testWidgets('troca o exercício por um do catálogo na edição', (tester) async {
      WgerService.client = MockClient((_) async => jsonResponse({'results': [exercicioWger(id: 91)]}));
      await app.preparar();
      await app.abrir(tester, WorkoutDetailsScreen(workoutId: treinoId));

      await tester.tap(find.byTooltip('Editar exercício'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Escolher do catálogo de exercícios'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Usar Supino reto no treino'));
      await tester.pumpAndSettle();
      expect(find.text('Catálogo: Supino reto'), findsOneWidget);

      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(app.workouts.findById(treinoId)!.exercicios.single.wgerId, 91);
    });

    testWidgets('compartilhar: se a janela do sistema falha, copia o resumo', (tester) async {
      // Simula o recurso nativo de compartilhamento falhando: o app cai no
      // plano B e copia o texto para a área de transferência.
      const canalShare = MethodChannel('dev.fluttercommunity.plus/share');
      final mensageiro = tester.binding.defaultBinaryMessenger;
      String? copiado;
      mensageiro.setMockMethodCallHandler(
          canalShare, (_) async => throw PlatformException(code: 'indisponivel'));
      mensageiro.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiado = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        mensageiro.setMockMethodCallHandler(canalShare, null);
        mensageiro.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await app.preparar();
      await app.abrir(tester, WorkoutDetailsScreen(workoutId: treinoId));
      await tester.tap(find.byTooltip('Compartilhar treino'));
      await tester.pumpAndSettle();

      expect(find.textContaining('O resumo foi copiado'), findsOneWidget);
      expect(copiado, contains('• Supino: 4x10 com 60 kg'));
    });
  });
}
