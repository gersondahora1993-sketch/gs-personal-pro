import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Identificadores dos produtos. Devem bater com os criados no painel do
/// RevenueCat e nas lojas (Google Play / App Store).
class ProdutoIds {
  static const entitlement = 'gs_pro';
  static const entradaMensal = 'gs_entrada_mensal';
  static const ilimitadoMensal = 'gs_ilimitado_mensal';
  static const ilimitadoTrimestral = 'gs_ilimitado_trimestral';
  static const ilimitadoSemestral = 'gs_ilimitado_semestral';
  static const ilimitadoAnual = 'gs_ilimitado_anual';
}

/// Abstração de pagamento via RevenueCat.
/// Sem a chave (--dart-define=REVENUECAT_KEY=...) roda em modo simulado (dev).
class PagamentoService {
  static bool _configurado = false;
  static bool get configurado => _configurado;

  static Future<void> inicializar() async {
    try {
      const key = String.fromEnvironment('REVENUECAT_KEY');
      if (key.isEmpty) {
        debugPrint('RevenueCat: sem chave → modo simulado.');
        return;
      }
      await Purchases.setLogLevel(LogLevel.info);
      await Purchases.configure(PurchasesConfiguration(key));
      _configurado = true;
      debugPrint('RevenueCat configurado.');
    } catch (e) {
      debugPrint('RevenueCat: falha ao configurar ($e). Seguindo em modo simulado.');
    }
  }

  static Future<List<Package>> ofertas() async {
    if (!_configurado) return [];
    try {
      final offerings = await Purchases.getOfferings();
      return offerings.current?.availablePackages ?? [];
    } catch (_) {
      return [];
    }
  }

  static Package? buscarPacote(List<Package> ofertas, String id) {
    try {
      return ofertas.firstWhere((p) => p.storeProduct.identifier == id);
    } catch (_) {
      return null;
    }
  }

  /// Efetua a compra. Retorna true se o usuário ficou com o acesso ativo.
  /// Em modo simulado (sem RevenueCat), retorna true para liberar.
  static Future<bool> comprar(Package pacote) async {
    if (!_configurado) return true;
    try {
      final info = await Purchases.purchasePackage(pacote);
      return info.entitlements.active.containsKey(ProdutoIds.entitlement);
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        debugPrint('Compra cancelada pelo usuário.');
      } else {
        debugPrint('Erro na compra: ${e.message}');
      }
      return false;
    } catch (e) {
      debugPrint('Erro inesperado na compra: $e');
      return false;
    }
  }

  static Future<bool> temAcesso() async {
    if (!_configurado) return false;
    try {
      final info = await Purchases.getCustomerInfo();
      return info.entitlements.active.containsKey(ProdutoIds.entitlement);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> restaurar() async {
    if (!_configurado) return false;
    try {
      final info = await Purchases.restorePurchases();
      return info.entitlements.active.containsKey(ProdutoIds.entitlement);
    } catch (_) {
      return false;
    }
  }
}
