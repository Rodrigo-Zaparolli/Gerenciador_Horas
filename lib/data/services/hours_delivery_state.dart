import 'package:flutter/foundation.dart';
import '../../core/platform/local_user_state.dart';
import '../../domain/models/dashboard_models.dart';

/// Local presentation of receipts only. Never authorizes retries or changes hours.
class HoursDeliveryState {
  static Future<void> Function(String uid, Map<String, dynamic> entries)?
      persist;
  static Future<void> saveAccount(String uid) async {
    final writer = persist;
    if (writer == null) throw StateError('Controle de envios indisponivel.');
    await writer(uid, read(uid));
  }

  /// Account receipts supplement the local cache; confirmation is never lost.
  static void mergeAccount(String uid, Iterable<Map<String, dynamic>> entries) {
    final saved = read(uid);
    for (final item in entries) {
      final key = identity('${item['target']}', '${item['date']}',
          '${item['start']}', '${item['end']}');
      final current = saved[key];
      if (current is Map &&
          current['state'] == 'confirmed' &&
          item['state'] != 'confirmed') continue;
      saved[key] = item;
    }
    LocalUserState.write(uid, feature, saved);
    revision.value++;
  }

  /// Missing proof means unknown, never permission to resend automatically.
  static int recoverMissing(String uid, Iterable<TimeLog> logs) {
    final saved = read(uid);
    var recovered = 0;
    for (final log in logs) {
      if (!log.isRegistered || log.startTime.isEmpty || log.endTime.isEmpty)
        continue;
      final key =
          identity(log.targetId, log.dateFormatted, log.startTime, log.endTime);
      if (saved.containsKey(key)) continue;
      saved[key] = {
        'target': log.targetId,
        'date': log.dateFormatted,
        'start': log.startTime,
        'end': log.endTime,
        'minutes': log.durationMinutes,
        'task': log.taskName ?? '',
        'client': log.projectName ?? '',
        'state': 'uncertain',
        'confirmationSource': 'missing_receipt'
      };
      recovered++;
    }
    LocalUserState.write(uid, feature, saved);
    revision.value++;
    return recovered;
  }

  static final revision = ValueNotifier<int>(0);
  static const feature = 'hours.delivery.receipts';
  static String identity(
          String target, String date, String start, String end) =>
      '$target|$date|$start|$end';
  static Map<String, dynamic> read(String? uid) =>
      LocalUserState.read(uid, feature) ?? {};
  static String? status(String? uid, TimeLog log) => (read(uid)[
          identity(log.targetId, log.dateFormatted, log.startTime, log.endTime)]
      as Map?)?['state'] as String?;

  static List<Map<String, dynamic>> pending(String? uid) => read(uid)
      .values
      .whereType<Map>()
      .where((item) => ['not_sent', 'uncertain'].contains(item['state']))
      .map((item) => Map<String, dynamic>.from(item))
      .toList();

  /// User attestation only: does not call E-Desk or modify registered time.
  static Future<bool> confirmExternalAccount(
      String uid, Map<String, dynamic> entry) async {
    final key = identity('${entry['target']}', '${entry['date']}',
        '${entry['start']}', '${entry['end']}');
    final current = read(uid)[key];
    if (current is! Map ||
        !['not_sent', 'uncertain'].contains(current['state'])) return false;
    final confirmed = {
      ...Map<String, dynamic>.from(current),
      'state': 'confirmed',
      'confirmationSource': 'user_edesk',
      'confirmedBy': uid,
      'confirmedAt': DateTime.now().toUtc().toIso8601String()
    };
    final writer = persist;
    if (writer == null) throw StateError('Controle de envios indisponivel.');
    await writer(uid, {key: confirmed});
    mergeAccount(uid, [confirmed]);
    return true;
  }

  static bool markRegisteredExternally(String uid, Map<String, dynamic> entry) {
    final saved = read(uid);
    final key = identity('${entry['target']}', '${entry['date']}',
        '${entry['start']}', '${entry['end']}');
    final current = saved[key];
    if (current is! Map ||
        !['not_sent', 'uncertain'].contains(current['state'])) {
      return false;
    }
    saved[key] = {
      ...Map<String, dynamic>.from(current),
      'state': 'confirmed',
      'confirmationSource': 'user_edesk',
      'confirmedBy': uid,
      'confirmedAt': DateTime.now().toUtc().toIso8601String()
    };
    LocalUserState.write(uid, feature, saved);
    revision.value++;
    return true;
  }

  static String record(String uid, Map<String, dynamic> request,
      {required bool confirmed,
      List<dynamic>? receipts,
      bool preserveConfirmed = false}) {
    final saved = read(uid);
    final entries = <Map<String, dynamic>>[];
    for (final work in (request['trabalhos'] as List? ?? [])) {
      for (final hour in (work['horas'] as List? ?? [])) {
        entries.add({
          'target': '${work['solicitacao']}_${work['idTrabalho']}',
          'date': '${hour['data']}',
          'start': '${hour['inicio']}',
          'end': '${hour['fim']}',
          'minutes': hour['duracaoMinutos'],
          'task': '${hour['tarefa'] ?? ''}',
          'client': '${hour['projeto'] ?? ''}',
        });
      }
    }
    final lines = <String>[];
    for (var i = 0; i < entries.length; i++) {
      final item = entries[i];
      final key =
          identity(item['target'], item['date'], item['start'], item['end']);
      if (preserveConfirmed && (saved[key] as Map?)?['state'] == 'confirmed')
        continue;
      final state = confirmed
          ? 'confirmed'
          : receipts?.length == entries.length
              ? '${receipts![i]['state']}'
              : 'uncertain';
      item['state'] = state == 'confirmed'
          ? 'confirmed'
          : state == 'new'
              ? 'not_sent'
              : 'uncertain';
      saved[identity(
          item['target'], item['date'], item['start'], item['end'])] = item;
      if (item['state'] != 'confirmed') {
        final minutes = (item['minutes'] as num?)?.round();
        final duration = minutes == null
            ? ''
            : ' · ${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
        lines.add(
            '${item['target'].toString().replaceFirst('_', '/')} · ${item['task']}\n${item['client']}\n'
            '${item['date']} · ${item['start']}–${item['end']}$duration · '
            '${item['state'] == 'not_sent' ? 'Não enviado' : 'Conferir no E-Desk: sem confirmação'}');
      }
    }
    LocalUserState.write(uid, feature, saved);
    revision.value++;
    return lines.isEmpty
        ? ''
        : '\n\nApontamentos pendentes:\n${lines.join('\n\n')}';
  }

  static List<String> previousPending(String uid, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return read(uid)
        .values
        .whereType<Map>()
        .where((item) {
          if (item['state'] == 'confirmed') return false;
          final parts = '${item['date']}'.split('/');
          if (parts.length != 3) return false;
          final day = int.tryParse(parts[0]),
              month = int.tryParse(parts[1]),
              year = int.tryParse(parts[2]);
          return day != null &&
              month != null &&
              year != null &&
              DateTime(year, month, day).isBefore(today);
        })
        .map((item) => '${item['target'].toString().replaceFirst('_', '/')} · '
            '${item['date']} · ${item['start']}–${item['end']} · '
            '${item['state'] == 'not_sent' ? 'Não enviado' : 'Sem confirmação'}')
        .toList();
  }
}
