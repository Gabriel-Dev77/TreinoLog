import { createHash, timingSafeEqual } from 'node:crypto';

/**
 * Compara dois tokens em tempo constante.
 * Os dois lados passam por SHA-256 antes: assim têm sempre o mesmo tamanho
 * e a comparação não revela nem o tamanho do token correto.
 */
export function tokensIguais(recebido, esperado) {
  const hash = (s) => createHash('sha256').update(String(s)).digest();
  return timingSafeEqual(hash(recebido), hash(esperado));
}

/**
 * Middleware de autenticação por token (cabeçalho `Authorization: Bearer <token>`).
 * O token vem da variável de ambiente API_TOKEN, nunca do código.
 * Sem token configurado, a API fica aberta (modo de desenvolvimento local).
 */
export function exigirToken(tokenEsperado) {
  return (req, res, next) => {
    if (!tokenEsperado) return next();

    const [tipo, recebido] = (req.get('authorization') ?? '').split(' ');
    if (tipo !== 'Bearer' || !recebido || !tokensIguais(recebido, tokenEsperado)) {
      return res.status(401).json({ erro: 'Acesso não autorizado: token ausente ou inválido' });
    }
    next();
  };
}
