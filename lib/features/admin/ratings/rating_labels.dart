const ratingLabels = <String, String>{
  'overall': 'Satisfação geral',
  'ease': 'Facilidade de uso',
  'design': 'Design e aparência',
  'performance': 'Desempenho',
  'features': 'Funcionalidades',
  'stability': 'Estabilidade',
  'trust': 'Confiança no sistema',
};

String ratingClassification(int stars) =>
    const {
      1: 'Muito insatisfeito',
      2: 'Insatisfeito',
      3: 'Regular',
      4: 'Muito bom',
      5: 'Excelente',
    }[stars] ??
    'Não avaliado';
