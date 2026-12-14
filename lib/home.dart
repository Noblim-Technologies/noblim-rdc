import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'diag.dart';
import 'net.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final search = TextEditingController();

  String _when(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    String t(int n) => n.toString().padLeft(2, '0');
    return '${t(d.day)}/${t(d.month)} ${t(d.hour)}:${t(d.minute)}';
  }

  Future<void> _connect(Pc p) async {
    var ok = false;
    try {
      ok = await launchUrl(rdpUri(p), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) toast(context, 'Instale o Windows App (Microsoft) para abrir a sessão.');
  }

  Future<void> _ping(Pc p) async {
    toast(context, 'Testando ${p.host}:${p.port}…');
    final ms = await tcpPing(p.host, p.port);
    if (!mounted) return;
    toast(
        context,
        ms == null
            ? 'Sem resposta em ${p.host}:${p.port}. PC desligado, RDP desativado ou firewall.'
            : 'RDP respondeu em $ms ms.');
  }

  Future<void> _wake(Pc p) async {
    final ok = await wake(p.mac);
    if (mounted) {
      toast(context, ok ? 'Pacote enviado. O PC pode levar cerca de 1 minuto para ligar.' : 'MAC inválido.');
    }
  }

  Future<void> _delete(Pc p) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: N.card,
        title: Text('Excluir ${p.name}?', style: N.head(18, ls: -.5)),
        content: Text('A senha salva também será apagada.', style: N.body(13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (yes == true) await store.remove(p);
  }

  void _go(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  Widget _act(BuildContext ctx, IconData i, String t, VoidCallback f, {bool danger = false}) => ListTile(
        leading: Icon(i, color: danger ? N.danger : N.violet),
        title: Text(t, style: N.body(14, c: danger ? N.danger : N.text)),
        onTap: () {
          Navigator.pop(ctx);
          f();
        },
      );

  void _actions(Pc p) => showModalBottomSheet(
        context: context,
        backgroundColor: N.card,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _act(ctx, Icons.health_and_safety, 'Diagnosticar', () => _go(DiagPage(p))),
            _act(ctx, Icons.desktop_windows, 'Conectar (Windows App)', () => _connect(p)),
            _act(ctx, Icons.network_check, 'Testar rede', () => _ping(p)),
            if (p.mac.isNotEmpty) _act(ctx, Icons.power_settings_new, 'Acordar PC (Wake-on-LAN)', () => _wake(p)),
            _act(ctx, p.fav ? Icons.star : Icons.star_border, p.fav ? 'Remover dos favoritos' : 'Favoritar', () {
              p.fav = !p.fav;
              store.save();
            }),
            _act(ctx, Icons.edit, 'Editar', () => _go(PcForm(pc: p))),
            _act(ctx, Icons.delete_outline, 'Excluir', () => _delete(p), danger: true),
          ]),
        ),
      );

  Widget _card(Pc p) {
    final l = p.last;
    final crit = (l?['crit'] ?? 0) as int, warn = (l?['warn'] ?? 0) as int;
    final color = l == null ? N.muted : crit > 0 ? N.danger : warn > 0 ? N.warn : N.mint;
    final status = l == null
        ? 'Ainda não diagnosticado'
        : '${crit > 0 ? '$crit crítico(s)' : warn > 0 ? '$warn alerta(s)' : 'Sem alertas'} · ${_when('${l['at']}')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _actions(p),
        child: GlassCard(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: N.head(18, ls: -.6)),
                const SizedBox(height: 4),
                Text('${p.host}:${p.port}${p.group.isEmpty ? '' : '  •  ${p.group}'}', style: N.body(12)),
                const SizedBox(height: 10),
                Row(children: [Dot(color), const SizedBox(width: 8), Text(status, style: N.body(11, c: color))]),
              ]),
            ),
            if (p.fav) const Icon(Icons.star, color: N.warn, size: 18),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Ambient(
          child: SafeArea(
            child: ListenableBuilder(
              listenable: Listenable.merge([store, search]),
              builder: (context, _) {
                final q = search.text.trim().toLowerCase();
                final list = store.pcs
                    .where((p) => q.isEmpty || '${p.name} ${p.host} ${p.group}'.toLowerCase().contains(q))
                    .toList()
                  ..sort((a, b) => a.fav != b.fav
                      ? (a.fav ? -1 : 1)
                      : a.name.toLowerCase().compareTo(b.name.toLowerCase()));
                return ListView(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 36),
                  children: [
                    Row(children: [
                      Image.asset('assets/brand/logo.png', height: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('NOBLIM', style: N.head(17, ls: .3)),
                          Text('REMOTE DESKTOP CONTROL',
                              style: N.body(8, c: const Color(0xFFA89FB6), w: FontWeight.w600)
                                  .copyWith(letterSpacing: 2.2, height: 1.2)),
                        ]),
                      ),
                      IconButton(
                        onPressed: () => _go(const SettingsPage()),
                        icon: const Icon(Icons.tune, color: N.muted),
                      ),
                    ]),
                    const SizedBox(height: 34),
                    Text('Seus PCs', style: N.head(38, ls: -2.4)),
                    const SizedBox(height: 8),
                    Text('Diagnóstico e acesso por IP, sem instalar nada no computador.', style: N.body(14)),
                    const SizedBox(height: 22),
                    NButton('Adicionar PC  +', () => _go(const PcForm())),
                    const SizedBox(height: 22),
                    if (store.pcs.length > 3) NField('Buscar', search),
                    if (store.pcs.isEmpty)
                      GlassCard(
                        child: Text(
                          'Nenhum PC ainda. Rode o script de preparo no Windows e cadastre o IP dele aqui.',
                          style: N.body(13),
                        ),
                      ),
                    for (final p in list) _card(p),
                  ],
                );
              },
            ),
          ),
        ),
      );
}

class PcForm extends StatefulWidget {
  const PcForm({super.key, this.pc});
  final Pc? pc;

  @override
  State<PcForm> createState() => _PcFormState();
}

class _PcFormState extends State<PcForm> {
  late final name = TextEditingController(text: widget.pc?.name);
  late final host = TextEditingController(text: widget.pc?.host);
  late final port = TextEditingController(text: '${widget.pc?.port ?? 3389}');
  late final user = TextEditingController(text: widget.pc?.user);
  late final group = TextEditingController(text: widget.pc?.group);
  late final mac = TextEditingController(text: widget.pc?.mac);
  final pass = TextEditingController();

  Future<void> _save() async {
    final h = host.text.trim();
    final pt = int.tryParse(port.text.trim()) ?? 0;
    final m = mac.text.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    String? err;
    if (name.text.trim().isEmpty) {
      err = 'Dê um nome ao PC.';
    } else if (!validHost(h)) {
      err = 'IP ou nome do computador inválido.';
    } else if (pt < 1 || pt > 65535) {
      err = 'Porta inválida.';
    } else if (mac.text.trim().isNotEmpty && m.length != 12) {
      err = 'MAC inválido (12 dígitos hexadecimais).';
    }
    if (err != null) {
      toast(context, err);
      return;
    }
    final p = widget.pc ?? Pc(id: DateTime.now().microsecondsSinceEpoch.toString(), name: '', host: '');
    if (p.host != h) p.pin = null; // endereço novo, certificado novo
    p.name = name.text.trim();
    p.host = h;
    p.port = pt;
    p.user = user.text.trim();
    p.group = group.text.trim();
    p.mac = mac.text.trim();
    if (widget.pc == null) store.pcs.add(p);
    if (pass.text.isNotEmpty) await store.setPassword(p, pass.text);
    await store.save();
    if (mounted) Navigator.pop(context);
  }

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
                  Expanded(child: Text(widget.pc == null ? 'Novo PC' : 'Editar PC', style: N.head(22, ls: -.8))),
                ]),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('01 / DADOS DO PC', style: N.tag()),
                    const SizedBox(height: 18),
                    NField('Nome', name),
                    NField('IP ou nome do computador', host, type: TextInputType.url),
                    NField('Porta RDP', port, type: TextInputType.number),
                    NField('Usuário (conta local administradora)', user),
                    NField(widget.pc == null ? 'Senha' : 'Senha (em branco mantém a atual)', pass, obscure: true),
                    NField('Grupo (opcional)', group),
                    NField('Endereço MAC (opcional, para Acordar PC)', mac),
                    const SizedBox(height: 4),
                    NButton('Salvar', _save),
                  ]),
                ),
              ],
            ),
          ),
        ),
      );
}
