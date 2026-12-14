import 'package:flutter/material.dart';

import 'analyzer.dart';
import 'net.dart';
import 'store.dart';
import 'theme.dart';
import 'winrm.dart';

class DiagPage extends StatefulWidget {
  const DiagPage(this.pc, {super.key});
  final Pc pc;

  @override
  State<DiagPage> createState() => _DiagPageState();
}

class _DiagPageState extends State<DiagPage> {
  bool busy = true;
  String? summary, error;
  List<Finding> findings = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<String?> _ask() => showDialog<String>(
        context: context,
        builder: (ctx) {
          final c = TextEditingController();
          return AlertDialog(
            backgroundColor: N.card,
            title: Text('Senha de ${widget.pc.user}', style: N.head(18, ls: -.5)),
            content: TextField(
              controller: c,
              obscureText: true,
              autofocus: true,
              style: N.body(14, c: Colors.white),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Entrar')),
            ],
          );
        },
      );

  Future<void> _run() async {
    final pc = widget.pc;
    if (pc.user.isEmpty || !validHost(pc.host)) {
      setState(() {
        busy = false;
        error = 'Defina o usuário e um IP válido no cadastro do PC.';
      });
      return;
    }
    final pw = (await store.password(pc)) ?? await _ask();
    if (pw == null || pw.isEmpty) {
      if (mounted) setState(() {
        busy = false;
        error = 'Senha não informada.';
      });
      return;
    }
    final ws = WinRm(pc.host, pc.user, pw, pin: pc.pin);
    try {
      final data = await ws.runDiagnostics();
      final f = analyze(data);
      pc.pin ??= ws.seenPin; // só fixa depois de a senha ser aceita
      pc.last = {
        'at': DateTime.now().toIso8601String(),
        'crit': f.where((x) => x.level == Level.crit).length,
        'warn': f.where((x) => x.level == Level.warn).length,
      };
      await store.save();
      if (mounted) {
        setState(() {
          summary = '${data['host']} • ${data['os']} • ${data['ram']} GB RAM';
          findings = f;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      ws.close();
      if (mounted) setState(() => busy = false);
    }
  }

  (String, Color) _status(Level l) => switch (l) {
        Level.crit => ('CRÍTICO', N.danger),
        Level.warn => ('ATENÇÃO', N.warn),
        Level.ok => ('TUDO CERTO', N.mint),
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Ambient(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 36),
              children: [
                Row(children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: N.muted),
                  ),
                  Expanded(child: Text('Diagnóstico', style: N.head(22, ls: -.8))),
                ]),
                const SizedBox(height: 12),
                Text('02 / ${widget.pc.name.toUpperCase()}', style: N.tag()),
                const SizedBox(height: 10),
                if (busy) ...[
                  const LinearProgressIndicator(
                      minHeight: 3, color: N.mint, backgroundColor: Color(0x14FFFFFF)),
                  const SizedBox(height: 12),
                  Text('Analisando ${widget.pc.host}…', style: N.body(13)),
                ],
                if (error != null) Text(error!, style: N.body(13, c: const Color(0xFFFFB6B6))),
                if (summary != null) Text(summary!, style: N.head(20, ls: -.6).copyWith(height: 1.3)),
                const SizedBox(height: 16),
                for (final f in findings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Dot(_status(f.level).$2),
                          const SizedBox(width: 9),
                          Text(_status(f.level).$1, style: N.tag(c: _status(f.level).$2)),
                        ]),
                        const SizedBox(height: 10),
                        Text(f.text, style: N.body(13, c: const Color(0xFFD6D0DF))),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}
