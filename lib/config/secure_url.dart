/// Validação das URLs dos serviços que o app acessa (Etapa 8).
///
/// Regra: toda comunicação com servidores usa HTTPS. A única exceção é o
/// backend rodando no próprio computador do desenvolvedor (localhost,
/// emulador ou rede local), e só em modo de desenvolvimento (debug).
Uri validarUrlBase(String url, {required bool permitirHttpLocal}) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) {
    throw ArgumentError.value(url, 'url', 'URL inválida');
  }
  if (uri.scheme == 'https') return uri;
  if (uri.scheme == 'http' && permitirHttpLocal && ehEnderecoLocal(uri.host)) return uri;
  throw ArgumentError.value(
    url,
    'url',
    'Conexão insegura bloqueada: use https:// (http:// só é aceito em '
        'desenvolvimento, para endereços locais)',
  );
}

/// `true` para endereços que não saem do computador/rede local.
bool ehEnderecoLocal(String host) {
  if (host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2') return true;
  final partes = host.split('.').map(int.tryParse).toList();
  if (partes.length != 4 || partes.contains(null)) return false;
  final [a, b, _, _] = partes;
  // Faixas privadas (RFC 1918): 10.x, 172.16–31.x e 192.168.x.
  return a == 10 || (a == 172 && b! >= 16 && b <= 31) || (a == 192 && b == 168);
}
