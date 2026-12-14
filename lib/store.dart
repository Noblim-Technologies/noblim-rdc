import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Pc {
  Pc({
    required this.id,
    required this.name,
    required this.host,
    this.port = 3389,
    this.user = '',
    this.group = '',
    this.mac = '',
    this.fav = false,
    this.pin,
    this.last,
  });

  String id, name, host, user, group, mac;
  int port;
  bool fav;

  /// Impressão digital (SHA-256) do certificado WinRM, fixada no primeiro acesso.
  String? pin;

  /// Resumo do último diagnóstico: {at, crit, warn}.
  Map<String, dynamic>? last;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'host': host, 'port': port, 'user': user,
        'group': group, 'mac': mac, 'fav': fav, 'pin': pin, 'last': last,
      };

  factory Pc.fromJson(Map<String, dynamic> j) => Pc(
        id: j['id'], name: j['name'], host: j['host'], port: j['port'] ?? 3389,
        user: j['user'] ?? '', group: j['group'] ?? '', mac: j['mac'] ?? '',
        fav: j['fav'] ?? false, pin: j['pin'],
        last: (j['last'] as Map?)?.cast<String, dynamic>(),
      );
}

class Store extends ChangeNotifier {
  final _vault = const FlutterSecureStorage();
  late SharedPreferences _p;

  List<Pc> pcs = [];
  bool audio = true, clipboard = true;
  int bpp = 32, icon = 0;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    try {
      pcs = [
        for (final e in jsonDecode(_p.getString('pcs') ?? '[]') as List)
          Pc.fromJson(Map<String, dynamic>.from(e as Map)),
      ];
    } catch (_) {
      pcs = [];
    }
    audio = _p.getBool('audio') ?? true;
    clipboard = _p.getBool('clipboard') ?? true;
    bpp = _p.getInt('bpp') ?? 32;
    icon = _p.getInt('icon') ?? 0;
  }

  Future<void> save() async {
    await _p.setString('pcs', jsonEncode(pcs.map((e) => e.toJson()).toList()));
    await _p.setBool('audio', audio);
    await _p.setBool('clipboard', clipboard);
    await _p.setInt('bpp', bpp);
    await _p.setInt('icon', icon);
    notifyListeners();
  }

  Future<String?> password(Pc p) async {
    try {
      return await _vault.read(key: 'pw:${p.id}');
    } catch (_) {
      return null;
    }
  }

  Future<void> setPassword(Pc p, String v) async {
    try {
      await _vault.write(key: 'pw:${p.id}', value: v);
    } catch (_) {}
  }

  Future<void> remove(Pc p) async {
    pcs.remove(p);
    try {
      await _vault.delete(key: 'pw:${p.id}');
    } catch (_) {}
    await save();
  }

  Future<void> wipe() async {
    pcs = [];
    try {
      await _vault.deleteAll();
    } catch (_) {}
    await save();
  }
}

final store = Store();
