import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'store.dart';
import 'theme.dart';

const iconNames = ['Original', 'Vidro neon', 'Dourado', 'Gelatina', 'Circuito'];
const _channel = MethodChannel('noblim/icon');

/// Troca o ícone da tela inicial (Android, via activity-alias). No iOS retorna false.
Future<bool> setLauncherIcon(int i) async {
  if (!Platform.isAndroid) return false;
  try {
    return await _channel.invokeMethod('set', {'index': i}) == true;
  } catch (_) {
    return false;
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Future<void> _pick(int i) async {
    final ok = await setLauncherIcon(i);
    store.icon = i;
    await store.save();
    if (!mounted) return;
    toast(
        context,
        ok
            ? 'Ícone alterado. O launcher pode levar alguns segundos para atualizar.'
            : Platform.isAndroid
                ? 'Não consegui trocar o ícone nesta versão do app.'
                : 'No iPhone o ícone da tela inicial fica o padrão. Sua escolha foi salva.');
  }

  Widget _tile(int i) {
    final sel = store.icon == i;
    return GestureDetector(
      onTap: () => _pick(i),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: sel ? N.mint : N.line, width: sel ? 2 : 1),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Image.asset('assets/brand/icon_$i.png', width: 54, height: 54),
          ),
        ),
        const SizedBox(height: 6),
        Text(iconNames[i], style: N.body(9, c: sel ? N.mint : N.muted)),
      ]),
    );
  }

  Widget _switch(String t, bool v, ValueChanged<bool> f) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t, style: N.body(14, c: N.text)),
        value: v,
        onChanged: (x) async {
          f(x);
          await store.save();
          if (mounted) setState(() {});
        },
      );

  Future<void> _wipe() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: N.card,
        title: Text('Apagar tudo?', style: N.head(18, ls: -.5)),
        content: Text('Remove todos os PCs e senhas salvos neste aparelho.', style: N.body(13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Apagar')),
        ],
      ),
    );
    if (yes == true) await store.wipe();
    if (yes == true && mounted) toast(context, 'Dados apagados.');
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
                  Expanded(child: Text('Configurações', style: N.head(22, ls: -.8))),
                ]),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('01 / ÍCONE DO APP', style: N.tag()),
                    const SizedBox(height: 18),
                    Wrap(spacing: 14, runSpacing: 16, children: [for (var i = 0; i < 5; i++) _tile(i)]),
                    if (!Platform.isAndroid) ...[
                      const SizedBox(height: 14),
                      Text('A troca do ícone da tela inicial só está disponível no Android.', style: N.body(11)),
                    ],
                  ]),
                ),
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('02 / SESSÃO REMOTA', style: N.tag()),
                    const SizedBox(height: 8),
                    _switch('Trazer o áudio do PC', store.audio, (v) => store.audio = v),
                    _switch('Compartilhar área de transferência', store.clipboard, (v) => store.clipboard = v),
                    _switch('Cores de 32 bits (desligado: 16 bits, mais leve)', store.bpp == 32,
                        (v) => store.bpp = v ? 32 : 16),
                    const SizedBox(height: 6),
                    Text(
                      'Estas opções vão no link para o Windows App. Cada versão do app da Microsoft decide quais aceita.',
                      style: N.body(11),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('03 / SEGURANÇA', style: N.tag()),
                    const SizedBox(height: 12),
                    Text(
                      'As senhas ficam no cofre do aparelho (Keychain no iPhone, Keystore no Android) e nunca vão no link da sessão. '
                      'O certificado de cada PC é fixado no primeiro diagnóstico e o app avisa se ele mudar.',
                      style: N.body(12),
                    ),
                    const SizedBox(height: 16),
                    NButton('Apagar PCs e senhas', _wipe, primary: false),
                  ]),
                ),
              ],
            ),
          ),
        ),
      );
}
