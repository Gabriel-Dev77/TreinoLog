// Monta uma tela do app com os estados globais (Provider) de verdade,
// mas com backend, catálogo e notificações falsos.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:treinolog/providers/hydration_provider.dart';
import 'package:treinolog/providers/settings_provider.dart';
import 'package:treinolog/providers/workout_provider.dart';
import 'package:treinolog/services/api_service.dart';
import 'package:treinolog/theme/app_theme.dart';

import 'agendador_falso.dart';
import 'servidor_falso.dart';

class AppDeTeste {
  final ServidorFalso servidor = ServidorFalso();
  late final AgendadorFalso agendador;
  late final SettingsProvider settings;
  late final HydrationProvider hydration;
  late final WorkoutProvider workouts;

  /// Cria os providers e (por padrão) já carrega os treinos do servidor falso.
  Future<void> preparar({
    AgendadorFalso? agendadorFalso,
    Map<String, Object> preferencias = const {},
    bool sincronizar = true,
  }) async {
    SharedPreferences.setMockInitialValues(preferencias);
    ApiService.client = servidor.client;
    agendador = agendadorFalso ?? AgendadorFalso();
    settings = SettingsProvider();
    await settings.carregar();
    hydration = HydrationProvider(settings, agendador);
    await hydration.carregar();
    workouts = WorkoutProvider();
    if (sincronizar) await workouts.refresh();
  }

  Widget envolver(Widget tela) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: hydration),
          ChangeNotifierProvider.value(value: workouts),
        ],
        child: MaterialApp(theme: AppTheme.build(), home: tela),
      );

  /// Desenha a tela e espera a primeira rodada de requisições terminar.
  Future<void> abrir(WidgetTester tester, Widget tela) async {
    // Tela alta para caber o formulário inteiro sem rolagem nos testes.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(envolver(tela));
    await tester.pumpAndSettle();
  }
}
