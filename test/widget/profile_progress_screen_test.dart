// Testes de widget das telas Perfil (configurações e lembretes) e Progresso.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:treinolog/screens/profile_screen.dart';
import 'package:treinolog/screens/progress_screen.dart';

import '../helpers/agendador_falso.dart';
import '../helpers/app_de_teste.dart';

void main() {
  late AppDeTeste app;

  setUp(() => app = AppDeTeste());

  group('Progresso', () {
    testWidgets('sem treinos mostra orientação', (tester) async {
      await app.preparar();
      await app.abrir(tester, const ProgressScreen());
      expect(find.textContaining('Ainda não há dados suficientes.'), findsOneWidget);
    });

    testWidgets('agrupa cargas por exercício e mostra a maior', (tester) async {
      app.servidor
        ..semear(data: DateTime(2026, 11, 1), exercicios: [
          {'nome': 'Supino', 'series': 4, 'repeticoes': 10, 'carga': 50},
          {'nome': 'Flexão', 'series': 3, 'repeticoes': 15, 'carga': 0},
        ])
        ..semear(data: DateTime(2026, 11, 8), exercicios: [
          {'nome': 'Supino', 'series': 4, 'repeticoes': 10, 'carga': 60},
        ]);
      await app.preparar();
      await app.abrir(tester, const ProgressScreen());

      expect(find.text('Supino'), findsOneWidget);
      expect(find.text('Maior carga registrada: 60.0 kg'), findsOneWidget);
      expect(find.text('Maior carga registrada: 0.0 kg'), findsOneWidget);
    });
  });

  group('Perfil', () {
    testWidgets('salva o nome e altera a meta de água', (tester) async {
      await app.preparar();
      await app.abrir(tester, const ProfileScreen());
      expect(find.text('Atleta'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Seu nome'), '  Gabriel ');
      await tester.tap(find.byTooltip('Salvar nome'));
      await tester.pumpAndSettle();
      expect(app.settings.nome, 'Gabriel');
      expect(find.text('Nome atualizado'), findsOneWidget);

      await tester.tap(find.byTooltip('Aumentar meta'));
      await tester.pumpAndSettle();
      expect(find.text('Meta diária: 9 copos'), findsOneWidget);
      await tester.tap(find.byTooltip('Diminuir meta'));
      await tester.pumpAndSettle();
      expect(find.text('Meta diária: 8 copos'), findsOneWidget);
    });

    testWidgets('liga, muda intervalo, testa e desliga os lembretes', (tester) async {
      await app.preparar();
      await app.abrir(tester, const ProfileScreen());

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('Lembretes ligados!'), findsOneWidget);
      expect(find.textContaining('Próximo lembrete:'), findsOneWidget);
      expect(app.agendador.agendados, isNotEmpty);

      await tester.tap(find.text('a cada 2h'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('a cada 3h').last);
      await tester.pumpAndSettle();
      expect(app.settings.intervaloHoras, 3);

      await tester.tap(find.text('Enviar lembrete de teste'));
      await tester.pumpAndSettle();
      expect(app.agendador.notificacoesImediatas, 1);
      expect(find.textContaining('Notificação de teste enviada'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text('Lembretes de água desligados'), findsOneWidget);
      expect(app.agendador.agendados, isEmpty);
    });

    testWidgets('permissão negada: explica e leva às configurações', (tester) async {
      await app.preparar(agendadorFalso: AgendadorFalso(permitido: false, usuarioPermite: false));
      await app.abrir(tester, const ProfileScreen());

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('Permissão de notificações negada'), findsOneWidget);
      expect(find.text('Abrir configurações'), findsOneWidget);
      await tester.tap(find.text('Abrir configurações'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Enviar lembrete de teste'));
      await tester.pumpAndSettle();
      expect(app.agendador.notificacoesImediatas, 0);
    });

    testWidgets('erro ao agendar aparece na tela', (tester) async {
      await app.preparar(agendadorFalso: AgendadorFalso()..falharAoAgendar = true);
      await app.abrir(tester, const ProfileScreen());

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tente desligar e ligar novamente'), findsOneWidget);
    });

    testWidgets('aparelho sem notificações: recurso indisponível', (tester) async {
      await app.preparar(agendadorFalso: AgendadorFalso(suportado: false));
      await app.abrir(tester, const ProfileScreen());

      expect(find.text('Indisponível neste dispositivo'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
    });
  });
}
