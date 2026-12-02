// Dados de exemplo no formato real da API do wger, usados nos testes.

import 'dart:convert';

import 'package:http/http.dart' as http;

/// Exemplo de item de `results`, no formato real do GET /exerciseinfo/ (resumido).
Map<String, dynamic> exercicioWger({
  int id = 73,
  bool comPortugues = true,
  bool comImagem = true,
}) =>
    {
      'id': id,
      'uuid': 'c0ab0f5f-0000-0000-0000-000000000000',
      'category': {'id': 11, 'name': 'Chest'},
      'muscles': [
        {'id': 4, 'name': 'Pectoralis major', 'name_en': 'Chest', 'is_front': true},
      ],
      'muscles_secondary': [
        {'id': 5, 'name': 'Triceps brachii', 'name_en': 'Triceps', 'is_front': false},
        {'id': 2, 'name': 'Anterior deltoid', 'name_en': '', 'is_front': true},
      ],
      'equipment': [
        {'id': 1, 'name': 'Barbell'},
        {'id': 8, 'name': 'Bench'},
      ],
      'images': comImagem
          ? [
              {
                'id': 1,
                'image': 'https://wger.de/media/exercise-images/73/bench.png',
                'is_main': true,
                'thumbnails': {
                  'small': 'https://wger.de/media/exercise-images/73/bench.small.png',
                  'medium': 'https://wger.de/media/exercise-images/73/bench.medium.png',
                },
              },
            ]
          : [],
      'translations': [
        {
          'id': 192,
          'name': 'Bench Press',
          'description': '<p>Lie on the bench.</p><ul><li>Lower the bar</li><li>Push up</li></ul>',
          'language': 2,
        },
        if (comPortugues)
          {
            'id': 900,
            'name': 'Supino reto',
            'description': '<p>Deite no banco &amp; empurre a barra.</p>',
            'language': 7,
          },
      ],
    };

http.Response jsonResponse(Object corpo, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(corpo)),
      status,
      headers: {'content-type': 'application/json'},
    );

