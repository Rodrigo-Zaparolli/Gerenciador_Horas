/// Activities supplied by the monthly internal-request workflow.
const monthlyWorkActivities = <String, String>{
  'PS - Deslocamento não cobrado (DN)':
      'Atividades de deslocamento para o cliente.',
  'PS - Atividades Internas':
      'Atividades que não estão relacionadas ao cliente.',
  'PS - Apoio comercial': 'Atividades relacionadas ao time comercial.',
  'PS - Apoio outras áreas': 'Estimativas, cadastros de bugs e melhorias.',
  'PS - Treinamentos internos':
      'Capacitações internas e conhecimento de produtos.',
  'PS - Investimento Limitação de Produto':
      'Ajustes de integrações entre os produtos Cyncly.',
  'PS - Investimento Estratégica/Novos Serv./Produto':
      'Análises e protótipos de negócios ainda não fechados.',
  'PS - Investimento Projeto Corporativo':
      'Projetos autorizados pela gestão. Informe o nome do projeto.',
  'PS - Investimento Serviços / Retrabalho': 'Ajuste de base padrão.',
  'PS - Investimento (Inteligência Artificial)':
      'Projetos de inteligência artificial.',
  'PS - Mercado Externo - Distribuidores': 'Apoio aos distribuidores.',
  'PS - Reuniões não cobráveis':
      'Reuniões internas sem vínculo com projetos de clientes.',
};

class MonthlyWorkDraft {
  MonthlyWorkDraft(
      {required String request,
      required DateTime month,
      required this.activity,
      String corporateProject = ''})
      : request = request.trim(),
        month = DateTime(month.year, month.month),
        corporateProject = corporateProject.trim();
  final String request, activity, corporateProject;
  final DateTime month;
  bool get requiresProjectName =>
      activity == 'PS - Investimento Projeto Corporativo';
  DateTime get end => DateTime(month.year, month.month + 1, 0);
  String get title =>
      requiresProjectName ? '$activity — $corporateProject' : activity;
  void validate() {
    if (!RegExp(r'^\d+$').hasMatch(request)) {
      throw const FormatException(
          'Informe o número da solicitação interna do mês.');
    }
    if (!monthlyWorkActivities.containsKey(activity)) {
      throw const FormatException(
          'Selecione uma atividade do fluxo de investimento.');
    }
    if (requiresProjectName && corporateProject.isEmpty) {
      throw const FormatException('Informe o nome do projeto corporativo.');
    }
  }
}
