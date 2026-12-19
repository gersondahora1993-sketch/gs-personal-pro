enum Objetivo { emagrecimento, hipertrofia, condicionamento }

extension ObjetivoX on Objetivo {
  String get label => switch (this) {
    Objetivo.emagrecimento => 'Emagrecimento',
    Objetivo.hipertrofia => 'Hipertrofia',
    Objetivo.condicionamento => 'Condicionamento',
  };
  static Objetivo from(String? v) {
    switch (v) {
      case 'emagrecimento': return Objetivo.emagrecimento;
      case 'condicionamento': return Objetivo.condicionamento;
      default: return Objetivo.hipertrofia;
    }
  }
}

enum StatusPagamento { pago, pendente, atrasado }

class Aluno {
  final String id;
  String nome;
  String telefone;
  String? fotoUrl;
  DateTime nascimento;
  double peso;
  double altura;
  Objetivo objetivo;
  String restricoes;
  String observacoes;
  bool ativo;
  String planoId;
  DateTime vencimento;
  bool avaliacaoPendente;
  bool autorizouFotos;
  String? codigoPersonal;
  DateTime? vinculadoEm;
  String? personalUid;

  Aluno({
    required this.id, required this.nome, required this.telefone,
    this.fotoUrl, required this.nascimento, required this.peso,
    required this.altura, required this.objetivo, this.restricoes = '',
    this.observacoes = '', this.ativo = true, required this.planoId,
    required this.vencimento, this.avaliacaoPendente = false,
    this.autorizouFotos = false, this.codigoPersonal, this.vinculadoEm,
    this.personalUid,
  });
  bool get vinculado => codigoPersonal != null && codigoPersonal!.isNotEmpty;

  Map<String, dynamic> toJson() => {
    'id': id, 'nome': nome, 'telefone': telefone, 'fotoUrl': fotoUrl,
    'nascimento': nascimento.toIso8601String(), 'peso': peso, 'altura': altura,
    'objetivo': objetivo.name, 'restricoes': restricoes, 'observacoes': observacoes,
    'ativo': ativo, 'planoId': planoId, 'vencimento': vencimento.toIso8601String(),
    'avaliacaoPendente': avaliacaoPendente, 'autorizouFotos': autorizouFotos,
    'codigoPersonal': codigoPersonal, 'vinculadoEm': vinculadoEm?.toIso8601String(),
    'personalUid': personalUid,
  };
  factory Aluno.fromJson(Map<String, dynamic> j) => Aluno(
    id: j['id'], nome: j['nome'] ?? '', telefone: j['telefone'] ?? '',
    fotoUrl: j['fotoUrl'], nascimento: DateTime.tryParse(j['nascimento'] ?? '') ?? DateTime(1995, 1, 1),
    peso: (j['peso'] as num?)?.toDouble() ?? 70, altura: (j['altura'] as num?)?.toDouble() ?? 1.70,
    objetivo: ObjetivoX.from(j['objetivo']), restricoes: j['restricoes'] ?? '',
    observacoes: j['observacoes'] ?? '', ativo: j['ativo'] ?? true,
    planoId: j['planoId'] ?? 'p1',
    vencimento: DateTime.tryParse(j['vencimento'] ?? '') ?? DateTime.now(),
    avaliacaoPendente: j['avaliacaoPendente'] ?? false,
    autorizouFotos: j['autorizouFotos'] ?? false,
    codigoPersonal: j['codigoPersonal'],
    vinculadoEm: j['vinculadoEm'] != null ? DateTime.tryParse(j['vinculadoEm']) : null,
    personalUid: j['personalUid'],
  );

  Aluno vincular(String codigo, {String? personalUid}) => Aluno(
    id: id, nome: nome, telefone: telefone, fotoUrl: fotoUrl,
    nascimento: nascimento, peso: peso, altura: altura, objetivo: objetivo,
    restricoes: restricoes, observacoes: observacoes, ativo: ativo, planoId: planoId,
    vencimento: vencimento,
    avaliacaoPendente: avaliacaoPendente, autorizouFotos: autorizouFotos,
    codigoPersonal: codigo, vinculadoEm: DateTime.now(),
    personalUid: personalUid ?? this.personalUid,
  );
}

String extrairCodigoConvite(String texto) {
  final t = texto.toUpperCase();
  // 1) Link completo: .../join/GS-XXXXXX
  final join = RegExp(r'JOIN/([A-Z]{2}-[A-Z0-9]{4,8})').firstMatch(t);
  if (join != null) return join.group(1)!;
  // 2) Código isolado de 6 caracteres (formato gerado pelo app)
  final exato = RegExp(r'\bGS-[A-Z0-9]{6}\b').firstMatch(t);
  if (exato != null) return exato.group(0)!;
  // 3) Formato legado
  final legado = RegExp(r'GS-[A-Z0-9]{4,8}').firstMatch(t);
  return legado?.group(0) ?? '';
}

String linkConvite(String codigo) =>
    'Treine comigo no GS Personal Pro! Use meu código $codigo ou abra: https://gs-personal-pro.web.app/join/$codigo';

class SessaoTreino {
  final String id;
  final String treinoId;
  final String alunoId;
  final DateTime inicio;
  DateTime? fim;
  Map<int, bool> checks;
  Map<int, double> cargas;
  int? nota;
  String? feedback;
  SessaoTreino({
    required this.id, required this.treinoId, required this.alunoId,
    required this.inicio, this.fim, Map<int, bool>? checks,
    Map<int, double>? cargas, this.nota, this.feedback,
  })  : checks = checks ?? {},
        cargas = cargas ?? {};

  bool get emAndamento => fim == null;
  int get concluidos => checks.values.where((v) => v).length;
  int get duracaoSeg => (fim ?? DateTime.now()).difference(inicio).inSeconds;
  String get duracaoFmt {
    final s = duracaoSeg;
    final m = s ~/ 60;
    if (m < 60) return '${m}min ${s % 60}s';
    return '${m ~/ 60}h ${m % 60}min';
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'treinoId': treinoId, 'alunoId': alunoId,
    'inicio': inicio.toIso8601String(), 'fim': fim?.toIso8601String(),
    'checks': checks.map((k, v) => MapEntry('$k', v)),
    'cargas': cargas.map((k, v) => MapEntry('$k', v)),
    'nota': nota, 'feedback': feedback,
  };
  factory SessaoTreino.fromJson(Map<String, dynamic> j) => SessaoTreino(
    id: j['id'], treinoId: j['treinoId'], alunoId: j['alunoId'],
    inicio: DateTime.tryParse(j['inicio'] ?? '') ?? DateTime.now(),
    fim: j['fim'] != null ? DateTime.tryParse(j['fim']) : null,
    checks: ((j['checks'] as Map?) ?? {}).map((k, v) => MapEntry(int.tryParse('$k') ?? 0, v == true)),
    cargas: ((j['cargas'] as Map?) ?? {}).map((k, v) => MapEntry(int.tryParse('$k') ?? 0, (v as num).toDouble())),
    nota: (j['nota'] as num?)?.toInt(), feedback: j['feedback'],
  );
}

class ExercicioRef {
  final String id;
  final String nome;
  final String grupo;
  final String descricao;
  final String imagemUrl;
  final String videoUrl;
  String videoLinkPersonalizado;
  ExercicioRef({required this.id, required this.nome, required this.grupo, required this.descricao, required this.imagemUrl, required this.videoUrl, this.videoLinkPersonalizado = ''});

  /// Vídeo efetivo: link do personal (prioridade) ou o demonstrativo padrão.
  String get videoEfetivo => videoLinkPersonalizado.isNotEmpty ? videoLinkPersonalizado : videoUrl;
  bool get isYouTube => videoEfetivo.contains('youtube.com') || videoEfetivo.contains('youtu.be');
}

class TreinoExercicio {
  final String exercicioId;
  int series;
  String repeticoes;
  int intervaloSeg;
  double cargaInicial;
  double? cargaAtual;
  bool concluido;
  String obs;
  TreinoExercicio({required this.exercicioId, this.series = 3, this.repeticoes = '12', this.intervaloSeg = 60, this.cargaInicial = 0, this.cargaAtual, this.concluido = false, this.obs = ''});
  Map<String, dynamic> toJson() => {'exercicioId': exercicioId, 'series': series, 'repeticoes': repeticoes, 'intervaloSeg': intervaloSeg, 'cargaInicial': cargaInicial, 'cargaAtual': cargaAtual, 'concluido': concluido, 'obs': obs};
  factory TreinoExercicio.fromJson(Map<String, dynamic> j) => TreinoExercicio(
    exercicioId: j['exercicioId'], series: (j['series'] as num?)?.toInt() ?? 3,
    repeticoes: '${j['repeticoes'] ?? '12'}', intervaloSeg: (j['intervaloSeg'] as num?)?.toInt() ?? 60,
    cargaInicial: (j['cargaInicial'] as num?)?.toDouble() ?? 0,
    cargaAtual: (j['cargaAtual'] as num?)?.toDouble(), concluido: j['concluido'] ?? false, obs: j['obs'] ?? '');
}

class Treino {
  final String id;
  final String alunoId;
  String letra;
  String titulo;
  DateTime data;
  List<TreinoExercicio> exercicios;
  bool ativo;
  Treino({required this.id, required this.alunoId, required this.letra, required this.titulo, required this.data, required this.exercicios, this.ativo = true});
  Map<String, dynamic> toJson() => {'id': id, 'alunoId': alunoId, 'letra': letra, 'titulo': titulo, 'data': data.toIso8601String(), 'exercicios': exercicios.map((e) => e.toJson()).toList(), 'ativo': ativo};
  factory Treino.fromJson(Map<String, dynamic> j) => Treino(
    id: j['id'], alunoId: j['alunoId'], letra: j['letra'] ?? 'A', titulo: j['titulo'] ?? '',
    data: DateTime.tryParse(j['data'] ?? '') ?? DateTime.now(),
    exercicios: ((j['exercicios'] as List?) ?? []).map((e) => TreinoExercicio.fromJson(Map<String, dynamic>.from(e))).toList(),
    ativo: j['ativo'] ?? true);
}

class Avaliacao {
  final String id;
  final String alunoId;
  final DateTime data;
  double peso;
  double altura;
  double cintura;
  double abdomen;
  double bracoDir;
  double coxaDir;
  // Medidas extras (cm, % gordura). 0 = não informado.
  double pescoco;
  double torax;
  double quadril;
  double bracoEsq;
  double antebraco;
  double coxaEsq;
  double panturrilha;
  double gordura;
  String observacao;
  List<String> fotos;
  Avaliacao({required this.id, required this.alunoId, required this.data, required this.peso, required this.altura, required this.cintura, required this.abdomen, required this.bracoDir, required this.coxaDir, this.pescoco = 0, this.torax = 0, this.quadril = 0, this.bracoEsq = 0, this.antebraco = 0, this.coxaEsq = 0, this.panturrilha = 0, this.gordura = 0, this.observacao = '', this.fotos = const []});
  double get imc => altura > 0 ? peso / (altura * altura) : 0;
  Map<String, dynamic> toJson() => {'id': id, 'alunoId': alunoId, 'data': data.toIso8601String(), 'peso': peso, 'altura': altura, 'cintura': cintura, 'abdomen': abdomen, 'bracoDir': bracoDir, 'coxaDir': coxaDir, 'pescoco': pescoco, 'torax': torax, 'quadril': quadril, 'bracoEsq': bracoEsq, 'antebraco': antebraco, 'coxaEsq': coxaEsq, 'panturrilha': panturrilha, 'gordura': gordura, 'observacao': observacao, 'fotos': fotos};
  factory Avaliacao.fromJson(Map<String, dynamic> j) => Avaliacao(
    id: j['id'], alunoId: j['alunoId'], data: DateTime.tryParse(j['data'] ?? '') ?? DateTime.now(),
    peso: (j['peso'] as num?)?.toDouble() ?? 0, altura: (j['altura'] as num?)?.toDouble() ?? 0,
    cintura: (j['cintura'] as num?)?.toDouble() ?? 0, abdomen: (j['abdomen'] as num?)?.toDouble() ?? 0,
    bracoDir: (j['bracoDir'] as num?)?.toDouble() ?? 0, coxaDir: (j['coxaDir'] as num?)?.toDouble() ?? 0,
    pescoco: (j['pescoco'] as num?)?.toDouble() ?? 0, torax: (j['torax'] as num?)?.toDouble() ?? 0,
    quadril: (j['quadril'] as num?)?.toDouble() ?? 0, bracoEsq: (j['bracoEsq'] as num?)?.toDouble() ?? 0,
    antebraco: (j['antebraco'] as num?)?.toDouble() ?? 0, coxaEsq: (j['coxaEsq'] as num?)?.toDouble() ?? 0,
    panturrilha: (j['panturrilha'] as num?)?.toDouble() ?? 0, gordura: (j['gordura'] as num?)?.toDouble() ?? 0,
    observacao: j['observacao'] ?? '', fotos: ((j['fotos'] as List?) ?? []).map((e) => '$e').toList());
}

class Pagamento {
  final String id;
  final String alunoId;
  double valor;
  DateTime vencimento;
  DateTime? pagoEm;
  String metodo;
  Pagamento({required this.id, required this.alunoId, required this.valor, required this.vencimento, this.pagoEm, this.metodo = 'Pix'});
  StatusPagamento get status {
    if (pagoEm != null) return StatusPagamento.pago;
    if (DateTime.now().isAfter(vencimento)) return StatusPagamento.atrasado;
    return StatusPagamento.pendente;
  }
  Map<String, dynamic> toJson() => {'id': id, 'alunoId': alunoId, 'valor': valor, 'vencimento': vencimento.toIso8601String(), 'pagoEm': pagoEm?.toIso8601String(), 'metodo': metodo};
  factory Pagamento.fromJson(Map<String, dynamic> j) => Pagamento(
    id: j['id'], alunoId: j['alunoId'], valor: (j['valor'] as num?)?.toDouble() ?? 0,
    vencimento: DateTime.tryParse(j['vencimento'] ?? '') ?? DateTime.now(),
    pagoEm: j['pagoEm'] != null ? DateTime.tryParse(j['pagoEm']) : null, metodo: j['metodo'] ?? 'Pix');
}

class Plano {
  final String id;
  String nome;
  double valor;
  int duracaoDias;
  Plano({required this.id, required this.nome, required this.valor, required this.duracaoDias});
  Map<String, dynamic> toJson() => {'id': id, 'nome': nome, 'valor': valor, 'duracaoDias': duracaoDias};
  factory Plano.fromJson(Map<String, dynamic> j) => Plano(
    id: j['id'], nome: j['nome'] ?? '', valor: (j['valor'] as num?)?.toDouble() ?? 0,
    duracaoDias: (j['duracaoDias'] as num?)?.toInt() ?? 30,
  );
}

class Aviso {
  final String id;
  final String alunoId;
  final String titulo;
  final String mensagem;
  final DateTime data;
  bool lido;
  Aviso({required this.id, required this.alunoId, required this.titulo, required this.mensagem, required this.data, this.lido = false});
  Map<String, dynamic> toJson() => {'id': id, 'alunoId': alunoId, 'titulo': titulo, 'mensagem': mensagem, 'data': data.toIso8601String(), 'lido': lido};
  factory Aviso.fromJson(Map<String, dynamic> j) => Aviso(
    id: j['id'], alunoId: j['alunoId'], titulo: j['titulo'] ?? '', mensagem: j['mensagem'] ?? '',
    data: DateTime.tryParse(j['data'] ?? '') ?? DateTime.now(), lido: j['lido'] ?? false);
}

class Usuario {
  final String id;            // uid do Firebase Auth
  String email;
  String nome;
  DateTime dataCadastro;
  bool ativo;
  bool isSuporte;
  Usuario({
    required this.id, required this.email, required this.nome,
    required this.dataCadastro, this.ativo = true, this.isSuporte = false,
  });
  Map<String, dynamic> toJson() => {
    'id': id, 'email': email, 'nome': nome,
    'dataCadastro': dataCadastro.toIso8601String(), 'ativo': ativo, 'isSuporte': isSuporte,
  };
  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
    id: j['id'], email: j['email'] ?? '', nome: j['nome'] ?? '',
    dataCadastro: DateTime.tryParse(j['dataCadastro'] ?? '') ?? DateTime.now(),
    ativo: j['ativo'] ?? true, isSuporte: j['isSuporte'] ?? false,
  );
}
