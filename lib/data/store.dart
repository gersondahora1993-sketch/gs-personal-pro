import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'cloud_sync.dart';
import 'mock_db.dart';

class Store {
  static const _k = 'gs_personal_pro_v1';
  static Future<void> save({
    required List<Aluno> alunos,
    required List<Treino> treinos,
    required List<Avaliacao> avaliacoes,
    required List<Pagamento> pagamentos,
    required List<Plano> planos,
    required List<Aviso> avisos,
    required List<Usuario> usuarios,
  }) async {
    final sp = await SharedPreferences.getInstance();
    final map = {
      'alunos': alunos.map((e) => e.toJson()).toList(),
      'treinos': treinos.map((e) => e.toJson()).toList(),
      'avaliacoes': avaliacoes.map((e) => e.toJson()).toList(),
      'pagamentos': pagamentos.map((e) => e.toJson()).toList(),
      'planos': planos.map((e) => e.toJson()).toList(),
      'avisos': avisos.map((e) => e.toJson()).toList(),
      'usuarios': usuarios.map((e) => e.toJson()).toList(),
    };
    await sp.setString(_k, jsonEncode(map));
  }

  static Future<bool> load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_k);
      if (raw == null) return false;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      MockDB.alunos = (map['alunos'] as List).map((e) => Aluno.fromJson(Map<String, dynamic>.from(e))).toList();
      MockDB.treinos = (map['treinos'] as List).map((e) => Treino.fromJson(Map<String, dynamic>.from(e))).toList();
      MockDB.avaliacoes = (map['avaliacoes'] as List).map((e) => Avaliacao.fromJson(Map<String, dynamic>.from(e))).toList();
      MockDB.pagamentos = (map['pagamentos'] as List).map((e) => Pagamento.fromJson(Map<String, dynamic>.from(e))).toList();
      MockDB.planos = (map['planos'] as List).map((e) => Plano.fromJson(Map<String, dynamic>.from(e))).toList();
      MockDB.avisos = (map['avisos'] as List).map((e) => Aviso.fromJson(Map<String, dynamic>.from(e))).toList();
      MockDB.usuarios = (map['usuarios'] as List).map((e) => Usuario.fromJson(Map<String, dynamic>.from(e))).toList();
      await loadSessoes();
      await loadVideoLinks();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---- Sessões check-in/check-out (chave própria p/ não quebrar saves antigos)
  static const _ks = 'gs_personal_pro_sessoes_v1';
  static List<SessaoTreino> sessoesCache = [];

  static Future<void> saveSessoes(List<SessaoTreino> sessoes) async {
    sessoesCache = List.from(sessoes);
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_ks, jsonEncode(sessoes.map((e) => e.toJson()).toList()));
  }

  static Future<List<SessaoTreino>> loadSessoes() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_ks);
      if (raw == null) return sessoesCache;
      sessoesCache = (jsonDecode(raw) as List).map((e) => SessaoTreino.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (_) {}
    return sessoesCache;
  }

  // ---- Código de convite do personal
  // Quando o personal tem conta (logado), o código é derivado do uid:
  // igual em todos os aparelhos e validado na nuvem.
  // Sem conta, usa um código local do aparelho (só vale nele).
  static const _kc = 'gs_personal_pro_convite_v1';
  static String? _codigo;
  static Future<String> getCodigoConvite() async {
    final uid = CloudSync.uid;
    if (uid != null && uid.isNotEmpty) {
      final code = CloudSync.codigoParaUid(uid);
      _codigo = code;
      await CloudSync.registrarConvite();
      return code;
    }
    if (_codigo != null) return _codigo!;
    final sp = await SharedPreferences.getInstance();
    var c = sp.getString(_kc);
    if (c == null || c.isEmpty) {
      const chars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
      final r = DateTime.now().millisecondsSinceEpoch;
      final buf = StringBuffer('GS-');
      var seed = r;
      for (var i = 0; i < 6; i++) { seed = (seed * 1103515245 + 12345) & 0x7fffffff; buf.write(chars[seed % chars.length]); }
      c = buf.toString();
      await sp.setString(_kc, c);
    }
    _codigo = c;
    return c;
  }

  static Future<String> regenerarCodigo() async {
    final uid = CloudSync.uid;
    if (uid != null && uid.isNotEmpty) {
      // Código da conta não muda: é igual em todos os aparelhos.
      return getCodigoConvite();
    }
    final sp = await SharedPreferences.getInstance();
    _codigo = null;
    await sp.remove(_kc);
    return getCodigoConvite();
  }

  // ---- Links de vídeo personalizados por exercício
  static const _kv = 'gs_personal_pro_videos_v1';
  static Future<void> saveVideoLink(String exercicioId, String url) async {
    final sp = await SharedPreferences.getInstance();
    Map<String, dynamic> map = {};
    try { map = Map<String, dynamic>.from(jsonDecode(sp.getString(_kv) ?? '{}')); } catch (_) {}
    if (url.isEmpty) { map.remove(exercicioId); } else { map[exercicioId] = url; }
    await sp.setString(_kv, jsonEncode(map));
    for (final e in MockDB.exercicios) { if (e.id == exercicioId) e.videoLinkPersonalizado = url; }
  }

  static Future<void> loadVideoLinks() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final map = Map<String, dynamic>.from(jsonDecode(sp.getString(_kv) ?? '{}'));
      for (final e in MockDB.exercicios) { e.videoLinkPersonalizado = '${map[e.id] ?? ''}'; }
    } catch (_) {}
  }

  static Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_k);
  }
}
