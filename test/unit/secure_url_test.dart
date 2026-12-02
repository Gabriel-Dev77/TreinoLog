// Etapa 8: comunicação segura. Garante que o app recusa http:// fora do
// ambiente local de desenvolvimento.

import 'package:flutter_test/flutter_test.dart';

import 'package:treinolog/config/api_config.dart';
import 'package:treinolog/config/secure_url.dart';
import 'package:treinolog/config/wger_config.dart';
import 'package:treinolog/utils/formatters.dart';

void main() {
  group('validarUrlBase', () {
    test('aceita https sempre', () {
      expect(validarUrlBase('https://api.exemplo.com', permitirHttpLocal: false).host,
          'api.exemplo.com');
    });

    test('recusa http para servidor da internet, mesmo em desenvolvimento', () {
      expect(() => validarUrlBase('http://api.exemplo.com', permitirHttpLocal: true),
          throwsArgumentError);
    });

    test('aceita http local só quando permitido (debug)', () {
      for (final url in [
        'http://localhost:3000',
        'http://10.0.2.2:3000',
        'http://192.168.0.10:3000',
        'http://172.20.1.5:3000',
      ]) {
        expect(validarUrlBase(url, permitirHttpLocal: true).scheme, 'http', reason: url);
        expect(() => validarUrlBase(url, permitirHttpLocal: false), throwsArgumentError,
            reason: url);
      }
    });

    test('recusa URL inválida e outros protocolos', () {
      expect(() => validarUrlBase('nada', permitirHttpLocal: true), throwsArgumentError);
      expect(() => validarUrlBase('ftp://localhost', permitirHttpLocal: true),
          throwsArgumentError);
    });
  });

  test('ehEnderecoLocal reconhece só as faixas privadas', () {
    expect(ehEnderecoLocal('127.0.0.1'), isTrue);
    expect(ehEnderecoLocal('10.1.2.3'), isTrue);
    expect(ehEnderecoLocal('172.15.0.1'), isFalse);
    expect(ehEnderecoLocal('172.32.0.1'), isFalse);
    expect(ehEnderecoLocal('8.8.8.8'), isFalse);
    expect(ehEnderecoLocal('wger.de'), isFalse);
  });

  test('configurações padrão: wger em https e backend local em debug', () {
    expect(WgerConfig.baseUrl, startsWith('https://'));
    expect(ApiConfig.baseUrl, anyOf('http://localhost:3000', 'http://10.0.2.2:3000'));
    // Nenhum token embutido no código: só vem de --dart-define.
    expect(ApiConfig.token, isEmpty);
  });

  test('formatarDataHora usa dois dígitos', () {
    expect(formatarDataHora(DateTime(2026, 3, 4, 7, 5)), '04/03/2026 às 07:05');
  });
}
