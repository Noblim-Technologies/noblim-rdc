import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:xml/xml.dart';

import 'diag_script.dart';

class _OpTimeout implements Exception {}

/// Cliente WinRM mínimo: HTTPS (5986) + Basic. O certificado do PC é autoassinado,
/// por isso a validação é ignorada (o tráfego continua criptografado).
class WinRm {
  WinRm(this.host, this.user, this.pass, {this.pin});
  final String host, user, pass;

  /// Impressão digital do certificado já conhecida (null no primeiro acesso).
  final String? pin;

  /// Impressão digital vista nesta conexão, para o app fixar depois do login bem-sucedido.
  String? seenPin;
  bool _mismatch = false;

  final _rnd = Random.secure();
  late final http.Client _c = _mk();

  static const _create = 'http://schemas.xmlsoap.org/ws/2004/09/transfer/Create';
  static const _delete = 'http://schemas.xmlsoap.org/ws/2004/09/transfer/Delete';
  static const _shellNs = 'http://schemas.microsoft.com/wbem/wsman/1/windows/shell';

  http.Client _mk() {
    final hc = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    hc.badCertificateCallback = (cert, h, p) {
      final fp = sha256.convert(cert.der).toString();
      if (pin != null && pin != fp) {
        _mismatch = true;
        return false;
      }
      seenPin = fp;
      return true;
    };
    return IOClient(hc);
  }

  String _uuid() {
    final h = List.generate(32, (_) => _rnd.nextInt(16).toRadixString(16)).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }

  String _env(String action, String body, {String? shell, String opts = ''}) => '''
<s:Envelope xmlns:s="http://www.w3.org/2003/05/soap-envelope" xmlns:a="http://schemas.xmlsoap.org/ws/2004/08/addressing" xmlns:w="http://schemas.dmtf.org/wbem/wsman/1/wsman.xsd" xmlns:rsp="$_shellNs">
<s:Header>
<a:To>https://$host:5986/wsman</a:To>
<w:ResourceURI s:mustUnderstand="true">$_shellNs/cmd</w:ResourceURI>
<a:ReplyTo><a:Address s:mustUnderstand="true">http://schemas.xmlsoap.org/ws/2004/08/addressing/role/anonymous</a:Address></a:ReplyTo>
<w:MaxEnvelopeSize s:mustUnderstand="true">153600</w:MaxEnvelopeSize>
<a:MessageID>uuid:${_uuid()}</a:MessageID>
<w:Locale xml:lang="en-US" s:mustUnderstand="false"/>
<w:OperationTimeout>PT120S</w:OperationTimeout>
<a:Action s:mustUnderstand="true">$action</a:Action>
${shell == null ? '' : '<w:SelectorSet><w:Selector Name="ShellId">$shell</w:Selector></w:SelectorSet>'}
$opts
</s:Header>
<s:Body>$body</s:Body>
</s:Envelope>''';

  void close() => _c.close();

  Future<XmlDocument> _post(String xml) async {
    http.Response r;
    try {
      r = await _c
          .post(
            Uri.https('$host:5986', '/wsman'),
            headers: {
              'Content-Type': 'application/soap+xml;charset=UTF-8',
              'Authorization': 'Basic ${base64.encode(utf8.encode('$user:$pass'))}',
            },
            body: utf8.encode(xml),
          )
          .timeout(const Duration(seconds: 150));
    } catch (_) {
      if (_mismatch) {
        throw 'O certificado deste PC mudou desde o primeiro acesso. Pode ser outro aparelho na rede. '
            'Se você reinstalou o Windows ou rodou o script de novo, edite o PC e salve para refixar.';
      }
      throw 'Não consegui falar com $host:5986. Rode o script de preparo no PC e confira a rede.';
    }
    final body = utf8.decode(r.bodyBytes);
    if (r.statusCode == 401) throw 'Usuário ou senha inválidos (ou login por senha desativado no PC).';
    if (r.statusCode == 500 && body.contains('2150858793')) throw _OpTimeout();
    if (r.statusCode != 200) throw 'O PC respondeu com erro ${r.statusCode}.';
    return XmlDocument.parse(body);
  }

  Future<Map<String, dynamic>> runDiagnostics() async {
    final cr = await _post(_env(
      _create,
      '<rsp:Shell><rsp:InputStreams>stdin</rsp:InputStreams>'
      '<rsp:OutputStreams>stdout stderr</rsp:OutputStreams></rsp:Shell>',
      opts: '<w:OptionSet><w:Option Name="WINRS_NOPROFILE">TRUE</w:Option>'
          '<w:Option Name="WINRS_CODEPAGE">65001</w:Option></w:OptionSet>',
    ));
    final shell = cr
        .findAllElements('Selector', namespace: '*')
        .firstWhere((e) => e.getAttribute('Name') == 'ShellId')
        .innerText;
    try {
      final enc = base64.encode([
        for (final u in diagScript.codeUnits) ...[u & 255, u >> 8],
      ]);
      final cmd = await _post(_env(
        '$_shellNs/Command',
        '<rsp:CommandLine><rsp:Command>powershell -NoProfile -NonInteractive '
        '-EncodedCommand $enc</rsp:Command></rsp:CommandLine>',
        shell: shell,
        opts: '<w:OptionSet><w:Option Name="WINRS_CONSOLEMODE_STDIN">TRUE</w:Option>'
            '<w:Option Name="WINRS_SKIP_CMD_SHELL">FALSE</w:Option></w:OptionSet>',
      ));
      final cid = cmd.findAllElements('CommandId', namespace: '*').first.innerText;

      final out = <int>[];
      var done = false;
      var tries = 0;
      while (!done) {
        XmlDocument? rx;
        try {
          rx = await _post(_env(
          '$_shellNs/Receive',
          '<rsp:Receive><rsp:DesiredStream CommandId="$cid">stdout stderr</rsp:DesiredStream></rsp:Receive>',
          shell: shell,
        ));
        } on _OpTimeout {
          if (++tries > 5) throw 'O PC demorou demais para responder ao diagnóstico.';
        }
        if (rx == null) continue;
        for (final s in rx.findAllElements('Stream', namespace: '*')) {
          final t = s.innerText.trim();
          if (s.getAttribute('Name') == 'stdout' && t.isNotEmpty) out.addAll(base64.decode(t));
        }
        done = rx
            .findAllElements('CommandState', namespace: '*')
            .any((e) => (e.getAttribute('State') ?? '').endsWith('Done'));
      }
      if (out.isEmpty) throw 'O PC não devolveu dados. A conta precisa ser administradora.';
      return jsonDecode(utf8.decode(out)) as Map<String, dynamic>;
    } finally {
      try {
        await _post(_env(_delete, '', shell: shell));
      } catch (_) {}
    }
  }
}
