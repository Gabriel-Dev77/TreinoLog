// Testes de widget da tela Início: resumo do dia, hidratação e faixa offline.

import 'package:flutter_test/flutter_test.dart';

import 'package:treinolog/screens/exercise_catalog_screen.dart';
import 'package:treinolog/screens/home_screen.dart';
import 'package:treinolog/services/api_service.dart';

import '../helpers/app_de_teste.dart';

void main() {
  late AppDeTeste app;

  setUp(() => app = AppDeTeste());

  testWidgets('mostra saudação padrão e dia sem treinos', (tester) async {
    await app.preparar();
    await app.abrir(tester, const HomeScreen());

    expect(find.text('Olá, Atleta!'), findsOneWidget);
    expect(find.text('Nenhum treino registrado hoje'), findsOneWidget);
    expect(find.text('Hidratação: 0 / 8 copos'), findsOneWidget);
    expect(find.text('Lembretes desligados. Ative na aba Perfil.'), findsOneWidget);
  });

  testWidgets('conta os treinos de hoje vindos do servidor', (tester) async {
    app.servidor.semear(data: DateTime.now(), exercicios: [
      {'nome': 'Supino', 'series': 4, 'repeticoes': 10, 'carga': 60},
      {'nome': 'Remada', 'series': 4, 'repeticoes': 10, 'carga': 50},
    ]);
    await app.preparar();
    await app.abrir(tester, const HomeScreen());

    expect(find.text('1 treino registrado hoje (2 exercícios)'), findsOneWidget);
  });

  testWidgets('registra e desfaz copos de água', (tester) async {
    await app.preparar();
    await app.abrir(tester, const HomeScreen());

    await tester.tap(find.text('Registrar copo de água'));
    await tester.pumpAndSettle();
    expect(find.text('Hidratação: 1 / 8 copos'), findsOneWidget);
    expect(find.text('Copo registrado (1/8)'), findsOneWidget);

    await tester.tap(find.byTooltip('Desfazer último copo'));
    await tester.pumpAndSettle();
    expect(find.text('Hidratação: 0 / 8 copos'), findsOneWidget);
    expect(find.text('Último copo desfeito (0/8)'), findsOneWidget);
  });

  testWidgets('ao atingir a meta, desabilita o botão e avisa', (tester) async {
    await app.preparar(preferencias: {'treinolog_agua_meta': 4});
    await app.abrir(tester, const HomeScreen());

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Registrar copo de água'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Meta atingida'), findsOneWidget);
    expect(find.textContaining('Meta de hidratação atingida'), findsOneWidget);
  });

  testWidgets('com lembretes ligados mostra o próximo horário', (tester) async {
    await app.preparar(preferencias: {'treinolog_lembretes_ativos': true});
    await app.abrir(tester, const HomeScreen());

    expect(find.textContaining('Próximo lembrete:'), findsOneWidget);
  });

  testWidgets('textos de lembretes para permissão negada, indisponível e erro', (tester) async {
    await app.preparar(preferencias: {'treinolog_lembretes_ativos': true});
    app.agendador.permitido = false;
    await app.hydration.reagendar();
    await app.abrir(tester, const HomeScreen());
    expect(find.textContaining('Lembretes bloqueados'), findsOneWidget);

    app.agendador
      ..permitido = true
      ..falharAoAgendar = true;
    await app.hydration.reagendar();
    await tester.pump();
    expect(find.text('Não foi possível agendar os lembretes.'), findsOneWidget);
  });

  testWidgets('faixa offline aparece sem servidor e some ao reconectar', (tester) async {
    await app.preparar();
    app.servidor.offline = true;
    await expectLater(app.workouts.refresh(), throwsA(isA<ApiException>()));
    await app.abrir(tester, const HomeScreen());

    expect(find.textContaining('Sem conexão com o servidor'), findsOneWidget);

    // Ainda sem rede: mostra o erro.
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível conectar'), findsOneWidget);

    app.servidor.offline = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Conexão com o servidor restabelecida'), findsOneWidget);
    expect(find.textContaining('Sem conexão com o servidor'), findsNothing);
  });

  testWidgets('abre o catálogo de exercícios', (tester) async {
    await app.preparar();
    await app.abrir(tester, const HomeScreen());

    await tester.tap(find.text('Catálogo de exercícios'));
    await tester.pumpAndSettle();
    expect(find.byType(ExerciseCatalogScreen), findsOneWidget);
    expect(find.textContaining('Digite pelo menos 3 letras'), findsOneWidget);
  });
}
