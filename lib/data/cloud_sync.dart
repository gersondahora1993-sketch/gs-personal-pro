import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cross_file/cross_file.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import 'mock_db.dart';

/// Espelha as coleções locais no Firestore quando online.
/// Estrutura: personal/{uid}/alunos, treinos, avaliacoes, pagamentos, avisos, usuarios.
/// Sem login ou sem Firebase configurado, os métodos só logam e retornam.
class CloudSync {
  static bool enabled = false;
  static String? uid;

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _col(String nome) {
    final owner = uid ?? 'demo';
    return _db.collection('personal').doc(owner).collection(nome);
  }

  static Future<void> pushAll({
    required List<Aluno> alunos,
    required List<Treino> treinos,
    required List<Avaliacao> avaliacoes,
    required List<Pagamento> pagamentos,
    required List<Plano> planos,
    required List<Aviso> avisos,
    required List<Usuario> usuarios,
    List<SessaoTreino> sessoes = const [],
  }) async {
    if (!enabled) return;
    try {
      final batch = _db.batch();
      for (final a in alunos) { batch.set(_col('alunos').doc(a.id), a.toJson()); }
      for (final t in treinos) { batch.set(_col('treinos').doc(t.id), t.toJson()); }
      for (final av in avaliacoes) { batch.set(_col('avaliacoes').doc(av.id), av.toJson()); }
      for (final p in pagamentos) { batch.set(_col('pagamentos').doc(p.id), p.toJson()); }
      for (final pl in planos) { batch.set(_col('planos').doc(pl.id), pl.toJson()); }
      for (final n in avisos) { batch.set(_col('avisos').doc(n.id), n.toJson()); }
      for (final u in usuarios) { batch.set(_col('usuarios').doc(u.id), u.toJson()); }
      for (final s in sessoes) { batch.set(_col('sessoes').doc(s.id), s.toJson()); }
      await batch.commit();
      debugPrint('CloudSync: push ok (${alunos.length} alunos, ${sessoes.length} sessões)');
    } catch (e) {
      debugPrint('CloudSync push falhou (segue offline): $e');
    }
  }

  static Future<String?> uploadFoto(String alunoId, String localPath, String nomeArquivo) async {
    if (!enabled || kIsWeb) return null;
    try {
      final owner = uid ?? 'demo';
      final ref = FirebaseStorage.instance.ref('personal/$owner/$alunoId/$nomeArquivo');
      final bytes = await XFile(localPath).readAsBytes();
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint('Upload foto falhou: $e');
      return null;
    }
  }

  /// Código de convite determinístico por conta: igual em todos os aparelhos
  /// do mesmo personal (derivado do uid). Formato GS-XXXXXX.
  static String codigoParaUid(String uid) {
    final limpo = uid.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    final base = (limpo + 'XXXXXX').substring(0, 6);
    return 'GS-$base';
  }

  /// Registra/atualiza o documento público de convite: convites/{CODIGO}.
  /// Leitura pública (para o aluno validar), escrita só do dono.
  static Future<void> registrarConvite() async {
    if (!enabled || uid == null) return;
    try {
      final codigo = codigoParaUid(uid!);
      await _db.collection('convites').doc(codigo).set({
        'uid': uid,
        'atualizadoEm': DateTime.now().toIso8601String(),
      });
      debugPrint('Convite registrado: $codigo');
    } catch (e) {
      debugPrint('Falha ao registrar convite: $e');
    }
  }

  /// Busca o personal dono de um código (usado no aparelho do aluno).
  /// Retorna {'uid': ..., 'atualizadoEm': ...} ou null se não existir.
  /// Lança exceção em erro de rede/permissão (para a tela distinguir os casos).
  static Future<Map<String, dynamic>?> buscarPersonalPorCodigo(String codigo) async {
    final doc = await _db.collection('convites').doc(codigo.toUpperCase()).get();
    if (!doc.exists) return null;
    return doc.data();
  }

  /// Publica o pacote do aluno (perfil + treinos + avaliações) numa área
  /// pública por código: convites/{CODIGO}/alunos|treinos|avaliacoes.
  /// Leitura pública (qualquer aparelho com o código), escrita só do dono.
  /// Chamado automaticamente após salvar dados e no botão de sincronizar.
  /// Retorna true se publicou com sucesso.
  static Future<bool> publicarPacoteCompleto() async {
    if (!enabled || uid == null) return false;
    try {
      final codigo = await _codigoDoDono();
      if (codigo.isEmpty) return false;
      final batch = _db.batch();
      final base = _db.collection('convites').doc(codigo);
      for (final a in MockDB.alunos) {
        batch.set(base.collection('alunos').doc(a.id), {...a.toJson(), 'ownerUid': uid});
      }
      for (final t in MockDB.treinos) {
        batch.set(base.collection('treinos').doc(t.id), {...t.toJson(), 'ownerUid': uid});
      }
      for (final av in MockDB.avaliacoes) {
        batch.set(base.collection('avaliacoes').doc(av.id), {...av.toJson(), 'ownerUid': uid});
      }
      await batch.commit();
      debugPrint('Pacote publicado para o código $codigo');
      return true;
    } catch (e) {
      debugPrint('Falha ao publicar pacote: $e');
      return false;
    }
  }

  static Future<String> _codigoDoDono() async {
    // Evita import circular com store.dart: deriva direto do uid.
    if (uid == null) return '';
    final code = codigoParaUid(uid!);
    await registrarConvite();
    return code;
  }

  /// Lista os alunos publicados de um personal (para o aluno escolher quem é).
  /// Lança exceção em erro de rede/permissão.
  static Future<List<Aluno>> listarAlunosPublicos(String codigo) async {
    final snap = await _db.collection('convites').doc(codigo.toUpperCase()).collection('alunos').get();
    return snap.docs.map((d) {
      final m = Map<String, dynamic>.from(d.data())..remove('ownerUid');
      return Aluno.fromJson(m);
    }).toList();
  }

  /// Baixa os treinos publicados de um aluno.
  /// Lança exceção em erro de rede/permissão.
  static Future<List<Treino>> baixarTreinosAluno(String codigo, String alunoId) async {
    final snap = await _db
        .collection('convites').doc(codigo.toUpperCase())
        .collection('treinos').where('alunoId', isEqualTo: alunoId).get();
    return snap.docs.map((d) {
      final m = Map<String, dynamic>.from(d.data())..remove('ownerUid');
      return Treino.fromJson(m);
    }).toList();
  }

  /// Baixa as avaliações publicadas de um aluno.
  /// Lança exceção em erro de rede/permissão.
  static Future<List<Avaliacao>> baixarAvaliacoesAluno(String codigo, String alunoId) async {
    final snap = await _db
        .collection('convites').doc(codigo.toUpperCase())
        .collection('avaliacoes').where('alunoId', isEqualTo: alunoId).get();
    return snap.docs.map((d) {
      final m = Map<String, dynamic>.from(d.data())..remove('ownerUid');
      return Avaliacao.fromJson(m);
    }).toList();
  }

  /// Exclui o aluno e tudo vinculado a ele na nuvem privada.
  static Future<void> excluirAlunoDaNuvem(String alunoId) async {
    if (!enabled || uid == null) return;
    try {
      final base = _db.collection('personal').doc(uid);
      await base.collection('alunos').doc(alunoId).delete();
      for (final col in ['treinos', 'avaliacoes', 'pagamentos', 'avisos', 'sessoes']) {
        final snap = await base.collection(col).where('alunoId', isEqualTo: alunoId).get();
        var batch = _db.batch();
        var n = 0;
        for (final d in snap.docs) {
          batch.delete(d.reference);
          if (++n >= 400) {
            await batch.commit();
            batch = _db.batch();
            n = 0;
          }
        }
        if (n > 0) await batch.commit();
      }
    } catch (e) {
      debugPrint('Falha ao excluir aluno da nuvem: $e');
    }
  }

  /// Remove o aluno e os dados dele do pacote público (convites/{codigo}).
  static Future<void> removerDoPacotePublico(String codigo, String alunoId) async {
    if (codigo.isEmpty) return;
    try {
      final base = _db.collection('convites').doc(codigo.toUpperCase());
      await base.collection('alunos').doc(alunoId).delete();
      for (final col in ['treinos', 'avaliacoes']) {
        final snap = await base.collection(col).where('alunoId', isEqualTo: alunoId).get();
        for (final d in snap.docs) {
          await d.reference.delete();
        }
      }
    } catch (e) {
      debugPrint('Falha ao remover do pacote público: $e');
    }
  }

  static Future<void> excluirTreinoDaNuvem(String treinoId) async {
    if (!enabled || uid == null) return;
    try {
      await _db.collection('personal').doc(uid).collection('treinos').doc(treinoId).delete();
    } catch (e) {
      debugPrint('Falha ao excluir treino da nuvem: $e');
    }
  }

  /// Remove um treino do pacote público.
  static Future<void> removerTreinoDoPacote(String codigo, String treinoId) async {
    if (codigo.isEmpty) return;
    try {
      await _db.collection('convites').doc(codigo.toUpperCase()).collection('treinos').doc(treinoId).delete();
    } catch (e) {
      debugPrint('Falha ao remover treino do pacote: $e');
    }
  }

  /// Baixa todos os dados da nuvem e retorna num mapa.
  static Future<Map<String, List>> pullAll() async {
    if (!enabled) return {};
    try {
      Future<List> docs(String nome) async =>
          (await _col(nome).get()).docs.map((d) => d.data()).toList();
      return {
        'alunos': (await docs('alunos')).map((e) => Aluno.fromJson(Map<String, dynamic>.from(e))).toList(),
        'treinos': (await docs('treinos')).map((e) => Treino.fromJson(Map<String, dynamic>.from(e))).toList(),
        'avaliacoes': (await docs('avaliacoes')).map((e) => Avaliacao.fromJson(Map<String, dynamic>.from(e))).toList(),
        'pagamentos': (await docs('pagamentos')).map((e) => Pagamento.fromJson(Map<String, dynamic>.from(e))).toList(),
        'planos': (await docs('planos')).map((e) => Plano.fromJson(Map<String, dynamic>.from(e))).toList(),
        'avisos': (await docs('avisos')).map((e) => Aviso.fromJson(Map<String, dynamic>.from(e))).toList(),
        'usuarios': (await docs('usuarios')).map((e) => Usuario.fromJson(Map<String, dynamic>.from(e))).toList(),
        'sessoes': (await docs('sessoes')).map((e) => SessaoTreino.fromJson(Map<String, dynamic>.from(e))).toList(),
      };
    } catch (e) {
      debugPrint('CloudSync pull falhou: $e');
      return {};
    }
  }
}
