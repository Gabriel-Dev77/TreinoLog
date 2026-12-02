// Testes da comunicação com o backend (ApiService), com servidor simulado.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:treinolog/models/exercise.dart';
import 'package:treinolog/models/workout.dart';
import 'package:treinolog/services/api_service.dart';

import '../helpers/servidor_falso.dart';

void main() {
  late ServidorFalso servidor;

  setUp(() {
    servidor = ServidorFalso();
    ApiService.client = servidor.client;
  });

  Workout treinoNovo() => Workout(
        id: 'temp',
        data: DateTime(2026, 12, 1, 18),
        exercicios: [
          Exercise(id: 'x', nome: 'Supino', series: 4, repeticoes: 10, carga: 60, wgerId: 73),
        ],
      );

  test('CRUD completo: criar, listar, editar e excluir', () async {
    final criado = await ApiService.criarTreino(treinoNovo());
    expect(criado.id, isNot('temp')); // id gerado pelo servidor
    expect(criado.exercicios.single.wgerId, 73);

    final lista = await ApiService.listarTreinos();
    expect(lista.single.id, criado.id);

    final editado = await ApiService.atualizarExercicio(
      criado.id,
      criado.exercicios.single.copyWith(carga: 70),
    );
    expect(editado.exercicios.single.carga, 70);

    await ApiService.excluirTreino(criado.id);
    expect(await ApiService.listarTreinos(), isEmpty);
  });

  test('envia JSON e não manda token quando nenhum está configurado', () async {
    await ApiService.criarTreino(treinoNovo());
    final req = servidor.requisicoes.single;
    expect(req.headers['Content-Type'], startsWith('application/json'));
    expect(req.headers.containsKey('Authorization'), isFalse);
    final corpo = jsonDecode(req.body) as Map<String, dynamic>;
    expect(corpo.containsKey('id'), isFalse); // o servidor é quem gera o id
  });

  test('token vai no cabeçalho Authorization (Bearer), nunca na URL', () {
    final h = ApiService.cabecalhos(token: 'abc123');
    expect(h['Authorization'], 'Bearer abc123');
    expect(ApiService.cabecalhos(token: '').containsKey('Authorization'), isFalse);
  });

  test('erro 400: usa a primeira mensagem de detalhe do backend', () async {
    ApiService.client = MockClient(
      (_) async => http.Response.bytes(
        utf8.encode(jsonEncode({'erro': 'Dados inválidos', 'detalhes': ['nome é obrigatório']})),
        400,
      ),
    );
    expect(
      () => ApiService.criarTreino(treinoNovo()),
      throwsA(isA<ApiException>()
          .having((e) => e.mensagem, 'mensagem', 'nome é obrigatório')
          .having((e) => e.status, 'status', 400)
          .having((e) => e.semConexao, 'semConexao', isFalse)),
    );
  });

  test('erro 401: mostra a mensagem do backend (token inválido)', () async {
    ApiService.client = MockClient(
      (_) async =>
          http.Response.bytes(utf8.encode(jsonEncode({'erro': 'Acesso não autorizado'})), 401),
    );
    expect(
      ApiService.listarTreinos,
      throwsA(isA<ApiException>().having((e) => e.toString(), 'mensagem', 'Acesso não autorizado')),
    );
  });

  test('erro sem corpo JSON: mensagem genérica com o código', () async {
    ApiService.client = MockClient((_) async => http.Response('<html>', 502));
    expect(
      ApiService.listarTreinos,
      throwsA(isA<ApiException>().having((e) => e.mensagem, 'mensagem', contains('502'))),
    );
  });

  test('servidor desligado: ApiException sem status (offline)', () async {
    servidor.offline = true;
    expect(
      ApiService.listarTreinos,
      throwsA(isA<ApiException>().having((e) => e.semConexao, 'semConexao', isTrue)),
    );
  });

  // testWidgets usa um relógio falso: os 8 s de timeout passam na hora.
  testWidgets('servidor lento: tempo esgotado vira ApiException', (tester) async {
    ApiService.client = MockClient((_) => Completer<http.Response>().future);
    final resultado = expectLater(
      ApiService.listarTreinos(),
      throwsA(isA<ApiException>().having((e) => e.mensagem, 'mensagem', contains('demorou'))),
    );
    await tester.pump(const Duration(seconds: 9));
    await resultado;
  });
}
