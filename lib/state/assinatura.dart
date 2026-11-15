import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PlanoTipo { gratis, entrada, ilimitado }

class Assinatura {
  final PlanoTipo tipo;
  final DateTime? expiraEm;
  final DateTime? inicioTeste;
  const Assinatura({this.tipo = PlanoTipo.gratis, this.expiraEm, this.inicioTeste});

  static const int diasTeste = 10;

  /// Teste grátis de 10 dias (sem cartão), apenas no plano grátis.
  bool get emTeste {
    if (tipo != PlanoTipo.gratis) return false;
    if (inicioTeste == null) return false;
    return DateTime.now().difference(inicioTeste!).inDays < diasTeste;
  }

  int get diasTesteRestantes {
    if (inicioTeste == null) return 0;
    final rest = diasTeste - DateTime.now().difference(inicioTeste!).inDays;
    return rest < 0 ? 0 : rest;
  }

  /// Plano efetivo considerando o teste e a expiração.
  PlanoTipo get planoEfetivo {
    if (emTeste) return PlanoTipo.ilimitado;
    if (tipo != PlanoTipo.gratis && expiraEm != null && expiraEm!.isBefore(DateTime.now())) {
      return PlanoTipo.gratis; // assinatura expirou
    }
    return tipo;
  }

  /// Limite de alunos. -1 = ilimitado.
  int get maxAlunos => switch (planoEfetivo) {
    PlanoTipo.gratis => 1,
    PlanoTipo.entrada => 3,
    PlanoTipo.ilimitado => -1,
  };

  /// Tem acesso além do plano grátis (teste ou assinatura paga).
  bool get pro => planoEfetivo != PlanoTipo.gratis;
  bool get ativa => pro;

  String get rotulo => switch (planoEfetivo) {
    PlanoTipo.gratis => 'Grátis',
    PlanoTipo.entrada => 'Entrada',
    PlanoTipo.ilimitado => 'Ilimitado',
  };
}

class AssinaturaNotifier extends StateNotifier<Assinatura> {
  AssinaturaNotifier() : super(const Assinatura());

  static const _kTipo = 'gs_assinatura_tipo_v2';
  static const _kExp = 'gs_assinatura_exp_v2';
  static const _kTeste = 'gs_assinatura_teste_v2';

  Future<void> carregar() async {
    final sp = await SharedPreferences.getInstance();
    final tipoStr = sp.getString(_kTipo);
    final tipo = tipoStr == null
        ? PlanoTipo.gratis
        : PlanoTipo.values.firstWhere((t) => t.name == tipoStr, orElse: () => PlanoTipo.gratis);
    final exp = sp.getString(_kExp);
    final teste = sp.getString(_kTeste);
    state = Assinatura(
      tipo: tipo,
      expiraEm: exp != null ? DateTime.tryParse(exp) : null,
      inicioTeste: teste != null ? DateTime.tryParse(teste) : null,
    );
  }

  /// Inicia o teste grátis de 10 dias na primeira entrada (uma única vez).
  Future<void> iniciarTeste() async {
    if (state.inicioTeste != null) return;
    final agora = DateTime.now();
    state = Assinatura(tipo: state.tipo, expiraEm: state.expiraEm, inicioTeste: agora);
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kTeste, agora.toIso8601String());
  }

  /// Assina um plano por N dias. Aqui entra o RevenueCat / in_app_purchase.
  Future<void> assinar(PlanoTipo tipo, {int? dias}) async {
    final exp = dias != null ? DateTime.now().add(Duration(days: dias)) : null;
    state = Assinatura(tipo: tipo, expiraEm: exp, inicioTeste: state.inicioTeste);
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kTipo, tipo.name);
    if (exp != null) {
      await sp.setString(_kExp, exp.toIso8601String());
    } else {
      await sp.remove(_kExp);
    }
  }

  Future<void> cancelar() async {
    state = Assinatura(inicioTeste: state.inicioTeste); // volta ao grátis
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kTipo);
    await sp.remove(_kExp);
  }
}

final assinaturaProvider =
    StateNotifierProvider<AssinaturaNotifier, Assinatura>((_) => AssinaturaNotifier());
