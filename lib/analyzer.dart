enum Level { crit, warn, ok }

class Finding {
  Finding(this.level, this.text);
  final Level level;
  final String text;
}

final _tempPath = RegExp(r'\\(Temp|Downloads|Public)\\', caseSensitive: false);

List<Finding> analyze(Map<String, dynamic> j) {
  final out = <Finding>[];
  List l(String k) => (j[k] as List?) ?? const [];
  final av = (j['av'] as Map?) ?? const {};

  for (final t in l('threats')) {
    out.add(Finding(Level.crit,
        'Ameaça detectada pelo Defender: ${t['n'] ?? 'desconhecida'} (${t['r'] ?? '-'})'));
  }

  if (av['on'] == null) {
    out.add(Finding(Level.warn, 'Não consegui ler o Defender. Pode haver outro antivírus instalado.'));
  } else if (av['on'] == false) {
    out.add(Finding(Level.crit, 'Antivírus desativado.'));
  } else if (av['rt'] == false) {
    out.add(Finding(Level.warn, 'Proteção em tempo real desativada.'));
  }
  final sig = av['sig'];
  if (sig is num && sig > 7) {
    out.add(Finding(Level.warn, 'Definições do antivírus com $sig dias de atraso.'));
  }

  for (final p in l('procs')) {
    if (p['s'] == 'Valid') continue;
    final bad = _tempPath.hasMatch('${p['p']}');
    out.add(Finding(bad ? Level.crit : Level.warn,
        '${bad ? 'Processo suspeito' : 'Processo sem assinatura válida'}: ${p['n']} (${p['p']})'));
  }

  for (final r in l('run')) {
    if (_tempPath.hasMatch('${r['v']}')) {
      out.add(Finding(Level.warn, 'Item de inicialização suspeito: ${r['n']} → ${r['v']}'));
    }
  }

  final fails = j['fails'];
  if (fails is num && fails >= 20) {
    out.add(Finding(Level.warn,
        '$fails falhas de login nas últimas 24h. Possível tentativa de invasão.'));
  }
  final nla = j['nla'];
  if (nla != null && nla != 1) out.add(Finding(Level.warn, 'Autenticação NLA do RDP desativada.'));
  if (l('admins').length > 3) {
    out.add(Finding(Level.warn, '${l('admins').length} contas administradoras: ${l('admins').join(', ')}'));
  }
  for (final d in l('disks')) {
    final t = d['t'], f = d['f'];
    if (t is num && f is num && t > 0 && f / t < 0.1) {
      out.add(Finding(Level.warn, 'Disco ${d['d']} com pouco espaço livre ($f GB de $t GB).'));
    }
  }

  if (out.isEmpty) out.add(Finding(Level.ok, 'Nenhum problema encontrado.'));
  out.sort((a, b) => a.level.index.compareTo(b.level.index));
  return out;
}
