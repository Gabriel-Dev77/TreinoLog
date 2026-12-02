// Etapa 8: análise estática do backend com ESLint.
// Rodar com: npm run lint
import js from '@eslint/js';
import globals from 'globals';

export default [
  { ignores: ['node_modules/', 'data/', 'coverage/'] },
  js.configs.recommended,
  {
    languageOptions: {
      ecmaVersion: 2024,
      sourceType: 'module',
      globals: globals.node,
    },
    rules: {
      // o 4º parâmetro (next) é obrigatório na assinatura do tratador de erros do Express
      'no-unused-vars': ['error', { argsIgnorePattern: '^(next|req|res)$' }],
      eqeqeq: 'error',
      'no-var': 'error',
      'prefer-const': 'error',
      'no-eval': 'error',
      'no-implied-eval': 'error',
      'no-new-func': 'error',
      curly: ['error', 'multi-line'],
    },
  },
];
