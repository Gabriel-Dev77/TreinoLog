// Agendador de lembretes falso: guarda o que seria agendado no Android,
// para os testes rodarem sem celular.

import 'package:treinolog/services/reminder_service.dart';
import 'package:treinolog/utils/reminder_planner.dart';

/// Agendador falso: guarda o que seria agendado no Android.
class AgendadorFalso implements AgendadorLembretes {
  AgendadorFalso({this.suportado = true, this.permitido = true, this.usuarioPermite = true});

  @override
  final bool suportado;
  bool permitido;
  bool usuarioPermite;

  /// Simula o sistema recusando o agendamento (status "erro").
  bool falharAoAgendar = false;
  List<LembreteAgendado> agendados = [];
  int notificacoesImediatas = 0;

  @override
  Future<void> inicializar() async {}

  @override
  Future<bool> permissaoConcedida() async => permitido;

  @override
  Future<bool> solicitarPermissao() async {
    permitido = usuarioPermite;
    return permitido;
  }

  @override
  Future<void> agendar(List<LembreteAgendado> lembretes) async {
    if (falharAoAgendar) throw Exception('falha simulada');
    agendados = lembretes;
  }

  @override
  Future<void> cancelarTodos() async => agendados = [];

  @override
  Future<void> mostrarAgora({required String titulo, required String corpo}) async =>
      notificacoesImediatas++;

  @override
  Future<bool> abrirConfiguracoes() async => true;
}
