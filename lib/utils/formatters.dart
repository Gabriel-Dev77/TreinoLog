// Formatação de datas usada nas telas e no texto compartilhado.

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

/// Ex: `22/11/2026 às 18:05`.
String formatarDataHora(DateTime d) =>
    '${_doisDigitos(d.day)}/${_doisDigitos(d.month)}/${d.year} às '
    '${_doisDigitos(d.hour)}:${_doisDigitos(d.minute)}';
