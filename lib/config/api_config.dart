import 'package:flutter/foundation.dart';

import 'secure_url.dart';

/// Endereço e credencial do backend.
///
/// Nada sensível fica escrito no código: os valores vêm de `--dart-define`
/// (ou de um arquivo `env.json`, que não vai para o Git):
///   flutter run --dart-define-from-file=env.json
///
/// Por padrão (desenvolvimento):
/// - Emulador Android: http://10.0.2.2:3000 (10.0.2.2 é o "localhost" do PC visto de dentro do emulador)
/// - Web, Windows, iOS Simulator: http://localhost:3000
///
/// Em build de produção (release) só endereços https:// são aceitos.
class ApiConfig {
  static const String _urlDefinida = String.fromEnvironment('API_URL');

  /// Token de acesso à API (opcional). Vazio = backend sem autenticação.
  static const String token = String.fromEnvironment('API_TOKEN');

  static String get baseUrl {
    final url = _urlDefinida.isNotEmpty ? _urlDefinida : _urlPadrao;
    // Lança ArgumentError se a URL for insegura (http fora do ambiente local).
    validarUrlBase(url, permitirHttpLocal: !kReleaseMode);
    return url;
  }

  static String get _urlPadrao {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  /// Tempo máximo de espera por uma resposta do servidor.
  static const Duration timeout = Duration(seconds: 8);
}
