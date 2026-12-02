// Testes do estado global de treinos (WorkoutProvider): sincronização com o
// backend, cache local e modo offline.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:treinolog/models/exercise.dart';
import 'package:treinolog/models/workout.dart';
import 'package:treinolog/providers/workout_provider.dart';
import 'package:treinolog/services/api_service.dart';

import '../helpers/servidor_falso.dart';

void main() {
  late ServidorFalso servidor;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    servidor = ServidorFalso();
    ApiService.client = servidor.client;
  });

  Workout treino(DateTime data) => Workout(
        id: WorkoutProvider.generateId(),
        data: data,
        exercicios: [Exercise(id: 'x', nome: 'Remada', series: 3, repeticoes: 12, carga: 40)],
      );

  test('refresh busca do servidor e ordena por data', () async {
    servidor.semear(data: DateTime(2026, 12, 2), exercicios: []);
    servidor.semear(data: DateTime(2026, 12, 1), exercicios: []);
    final p = WorkoutProvider();
    await p.refresh();
    expect(p.workouts.map((w) => w.data.day), [1, 2]);
    expect(p.offline, isFalse);
  });

  test('sem conexão: marca offline e mantém o cache para a próxima abertura', () async {
    final p = WorkoutProvider();
    await p.addWorkout(treino(DateTime(2026, 12, 1)));

    servidor.offline = true;
    final reaberto = WorkoutProvider();
    await reaberto.init(); // lê o cache e tenta sincronizar em segundo plano
    await Future<void>.delayed(Duration.zero);
    expect(reaberto.workouts, hasLength(1));
    expect(reaberto.offline, isTrue);
  });

  test('cache corrompido é ignorado', () async {
    SharedPreferences.setMockInitialValues({'treinolog_workouts': '{isso não é json'});
    servidor.offline = true;
    final p = WorkoutProvider();
    await p.init();
    expect(p.workouts, isEmpty);
  });

  test('add, update e remove atualizam a lista e os dias', () async {
    final p = WorkoutProvider();
    final hoje = DateTime.now();
    await p.addWorkout(treino(hoje));
    final salvo = p.workouts.single;
    expect(p.treinosDoDia(hoje), hasLength(1));
    expect(p.findById(salvo.id), isNotNull);
    expect(p.findById('nao-existe'), isNull);

    await p.updateExercise(salvo.id, salvo.exercicios.single.copyWith(carga: 45));
    expect(p.workouts.single.exercicios.single.carga, 45);

    await p.removeWorkout(salvo);
    expect(p.workouts, isEmpty);
  });

  test('remover treino que já não existe no servidor (404) só tira da lista', () async {
    final p = WorkoutProvider();
    await p.addWorkout(treino(DateTime(2026, 12, 1)));
    servidor.treinos.clear();
    await p.removeWorkout(p.workouts.single);
    expect(p.workouts, isEmpty);
  });

  test('falhas do servidor são repassadas e não alteram a lista', () async {
    final p = WorkoutProvider();
    await p.addWorkout(treino(DateTime(2026, 12, 1)));
    final salvo = p.workouts.single;

    servidor.statusErro = 500;
    await expectLater(p.addWorkout(treino(DateTime(2026, 12, 2))), throwsA(isA<ApiException>()));
    await expectLater(
      p.updateExercise(salvo.id, salvo.exercicios.single.copyWith(carga: 1)),
      throwsA(isA<ApiException>()),
    );
    await expectLater(p.removeWorkout(salvo), throwsA(isA<ApiException>()));
    await expectLater(p.refresh(), throwsA(isA<ApiException>()));
    expect(p.workouts.single.exercicios.single.carga, 40);
    expect(p.offline, isFalse); // erro do servidor não é "sem conexão"
  });
}
