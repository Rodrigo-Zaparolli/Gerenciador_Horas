import 'dart:convert';

class JarvisRequest {
  final String id, action, project, body, start, end, date;
  const JarvisRequest({required this.id, required this.action,
    required this.project, required this.body, required this.start,
    required this.end, required this.date});

  factory JarvisRequest.parse(String raw, {DateTime? now}) {
    if (raw.length > 8000) throw const FormatException('Pedido muito longo.');
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic> || data['version'] != 1 ||
        !['hours','comment','email'].contains(data['action'])) {
      throw const FormatException('Pedido JARVIS inválido.');
    }
    String field(String name, int limit) {
      final value = data[name];
      if (value is! String || value.length > limit) throw const FormatException('Campo inválido.');
      return value.trim();
    }
    final id = field('id', 32);
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(id)) throw const FormatException('Identificador inválido.');
    final created = DateTime.tryParse(field('created', 40));
    final clock = (now ?? DateTime.now()).toUtc();
    if (created == null || !created.isUtc ||
        clock.difference(created) > const Duration(minutes:10) ||
        created.difference(clock) > const Duration(seconds:60)) {
      throw const FormatException('Pedido expirado. Faça um novo pedido no JARVIS.');
    }
    return JarvisRequest(id:id, action:data['action'] as String,
      project:field('project',200), body:field('body',3000),
      start:field('start',5), end:field('end',5), date:field('date',10));
  }
}
