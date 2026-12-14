import 'dart:io';

import 'store.dart';

final _hostRe = RegExp(r'^[A-Za-z0-9]([A-Za-z0-9.\-]{0,251}[A-Za-z0-9])?$');

/// Aceita IPv4 e nomes de computador. Rejeita qualquer caractere que possa quebrar o XML ou o link.
bool validHost(String h) => _hostRe.hasMatch(h);

/// Tempo (ms) para abrir a porta, ou null se não respondeu em 3 s.
Future<int?> tcpPing(String host, int port) async {
  final sw = Stopwatch()..start();
  try {
    final s = await Socket.connect(host, port, timeout: const Duration(seconds: 3));
    s.destroy();
    return sw.elapsedMilliseconds;
  } catch (_) {
    return null;
  }
}

/// Wake-on-LAN: pacote mágico por broadcast (funciona na mesma rede do PC).
Future<bool> wake(String mac) async {
  final hex = mac.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
  if (hex.length != 12) return false;
  final b = [for (var i = 0; i < 12; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)];
  final pkt = [...List.filled(6, 255), for (var i = 0; i < 16; i++) ...b];
  final s = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  s.broadcastEnabled = true;
  s.send(pkt, InternetAddress('255.255.255.255'), 9);
  s.close();
  return true;
}

/// Link rdp:// do Windows App (Microsoft). Os parâmetros extras dependem da versão do app.
/// A senha nunca vai no link.
Uri rdpUri(Pc p) {
  final kv = {
    'full address': 's:${p.host}:${p.port}',
    if (p.user.isNotEmpty) 'username': 's:${p.user}',
    'session bpp': 'i:${store.bpp}',
    'audiomode': 'i:${store.audio ? 0 : 2}',
    'redirectclipboard': 'i:${store.clipboard ? 1 : 0}',
    'authentication level': 'i:2',
    'enablecredsspsupport': 'i:1',
  };
  final q = kv.entries
      .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');
  return Uri.parse('rdp://$q');
}
