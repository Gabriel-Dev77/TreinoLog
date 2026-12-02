// Backend falso em memória: responde como a API REST do TreinoLog
// (GET/POST/PUT/DELETE /workouts), sem rede. Usado com ApiService.client.

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class ServidorFalso {
  final List<Map<String, dynamic>> treinos = [];
  final List<http.Request> requisicoes = [];

  /// Simula servidor desligado / sem internet.
  bool offline = false;

  /// Força todas as respostas a falharem com este status.
  int? statusErro;

  int _seq = 0;

  late final http.Client client = MockClient(_responder);

  /// Cadastra um treino direto no "banco" do servidor e devolve o id.
  String semear({required DateTime data, required List<Map<String, Object?>> exercicios}) {
    final id = 't${++_seq}';
    treinos.add({
      'id': id,
      'data': data.toIso8601String(),
      'exercicios': [
        for (final e in exercicios) {'wgerId': null, ...e, 'id': 'e${++_seq}'},
      ],
    });
    return id;
  }

  Future<http.Response> _responder(http.Request req) async {
    requisicoes.add(req);
    if (offline) throw http.ClientException('sem rede');
    if (statusErro != null) {
      return _json({'erro': 'Falha simulada', 'detalhes': <String>[]}, statusErro!);
    }

    final seg = req.url.pathSegments; // workouts / :id / exercises / :exId
    switch (req.method) {
      case 'GET':
        return _json(treinos);
      case 'POST':
        final corpo = jsonDecode(req.body) as Map<String, dynamic>;
        final id = semear(
          data: DateTime.parse(corpo['data'] as String),
          exercicios: [
            for (final e in corpo['exercicios'] as List<dynamic>) e as Map<String, dynamic>,
          ],
        );
        return _json(_buscar(id)!, 201);
      case 'PUT':
        final treino = _buscar(seg[1]);
        final exercicios = treino?['exercicios'] as List<dynamic>?;
        final i = exercicios?.indexWhere((e) => (e as Map<String, dynamic>)['id'] == seg[3]) ?? -1;
        if (treino == null || i < 0) return _json({'erro': 'Treino ou exercício não encontrado'}, 404);
        exercicios![i] = {...jsonDecode(req.body) as Map<String, dynamic>, 'id': seg[3]};
        return _json(treino);
      case 'DELETE':
        final antes = treinos.length;
        treinos.removeWhere((t) => t['id'] == seg[1]);
        return antes == treinos.length
            ? _json({'erro': 'Treino não encontrado'}, 404)
            : http.Response('', 204);
    }
    return _json({'erro': 'Rota não encontrada'}, 404);
  }

  Map<String, dynamic>? _buscar(String id) {
    for (final t in treinos) {
      if (t['id'] == id) return t;
    }
    return null;
  }

  static http.Response _json(Object corpo, [int status = 200]) => http.Response.bytes(
        utf8.encode(jsonEncode(corpo)),
        status,
        headers: {'content-type': 'application/json'},
      );
}
