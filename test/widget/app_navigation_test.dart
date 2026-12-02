// Teste de widget do app completo: navegação pelas abas da barra inferior.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:treinolog/main.dart';

import '../helpers/app_de_teste.dart';

void main() {
  testWidgets('navega pelas 5 abas e reage ao app voltar para a tela', (tester) async {
    final app = AppDeTeste();
    await app.preparar();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: app.settings),
        ChangeNotifierProvider.value(value: app.hydration),
        ChangeNotifierProvider.value(value: app.workouts),
      ],
      child: const TreinoLogApp(),
    ));
    await tester.pumpAndSettle();

    final barra = find.byType(BottomNavigationBar);
    int abaAtual() => tester.widget<BottomNavigationBar>(barra).currentIndex;

    for (final (indice, rotulo) in [(1, 'Novo Treino'), (2, 'Histórico'), (3, 'Progresso'), (4, 'Perfil'), (0, 'Início')]) {
      await tester.tap(find.descendant(of: barra, matching: find.text(rotulo)));
      await tester.pumpAndSettle();
      expect(abaAtual(), indice, reason: rotulo);
    }

    // Simula o usuário saindo e voltando para o app.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Olá, Atleta!'), findsOneWidget);
  });
}
