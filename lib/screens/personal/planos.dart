import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../core/pagamento.dart';
import '../../state/assinatura.dart';

/// Tela de adesão (paywall) — Grátis, Entrada e Ilimitado.
class PlanosScreen extends ConsumerStatefulWidget {
  const PlanosScreen({super.key});
  @override
  ConsumerState<PlanosScreen> createState() => _PlanosScreenState();
}

class _PlanosScreenState extends ConsumerState<PlanosScreen> {
  int _periodo = 0; // índice do período do Ilimitado
  bool _loading = false;
  List<Package> _ofertas = [];

  static const _periodos = [
    ('Mensal', 'R\$ 39,90', 'por mês', 30),
    ('Trimestral', 'R\$ 109,90', 'pagamento único a cada 3 meses', 90),
    ('Semestral', 'R\$ 203,90', 'pagamento único a cada 6 meses', 180),
    ('Anual', 'R\$ 383,90', 'pagamento único a cada 12 meses', 365),
  ];

  @override
  void initState() {
    super.initState();
    _carregarOfertas();
  }

  Future<void> _carregarOfertas() async {
    if (!PagamentoService.configurado) return;
    final of = await PagamentoService.ofertas();
    if (mounted) setState(() => _ofertas = of);
  }

  String _produtoId(PlanoTipo tipo, int dias) {
    if (tipo == PlanoTipo.entrada) return ProdutoIds.entradaMensal;
    return switch (dias) {
      90 => ProdutoIds.ilimitadoTrimestral,
      180 => ProdutoIds.ilimitadoSemestral,
      365 => ProdutoIds.ilimitadoAnual,
      _ => ProdutoIds.ilimitadoMensal,
    };
  }

  Future<void> _assinar(PlanoTipo tipo, int dias) async {
    setState(() => _loading = true);
    // Compra real via RevenueCat (quando configurado); senão, simula.
    if (PagamentoService.configurado) {
      final pacote = PagamentoService.buscarPacote(_ofertas, _produtoId(tipo, dias));
      if (pacote == null) {
        if (mounted) {
          setState(() => _loading = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produto não encontrado na loja.')));
        }
        return;
      }
      final pago = await PagamentoService.comprar(pacote);
      if (!pago) {
        if (mounted) setState(() => _loading = false);
        return;
      }
    }
    await ref.read(assinaturaProvider.notifier).assinar(tipo, dias: dias);
    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Assinatura ativada! 🎉')));
    context.go('/personal');
  }

  Future<void> _restaurar() async {
    final ok = await PagamentoService.restaurar();
    if (!mounted) return;
    if (ok) {
      await ref.read(assinaturaProvider.notifier).assinar(PlanoTipo.ilimitado, dias: 365);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Compra restaurada! 🎉')));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nenhuma compra para restaurar.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(assinaturaProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Center(child: Icon(Icons.workspace_premium, color: Color(0xFFF59E0B), size: 56)),
          const SizedBox(height: 8),
          const Center(child: Text('GS Personal Pro', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white))),
          const Center(child: Text('Escolha o plano ideal para o seu trabalho', style: TextStyle(color: Colors.white70))),
          const SizedBox(height: 16),
          if (a.emTeste)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.green.shade900, borderRadius: BorderRadius.circular(12)),
              child: Text('🎁 Você está no teste grátis — ${a.diasTesteRestantes} dia(s) restantes, sem precisar de cartão.', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            )
          else if (a.pro)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.green.shade900, borderRadius: BorderRadius.circular(12)),
              child: Text('Plano ${a.rotulo} ativo${a.expiraEm != null ? ' até ${DateFormat('dd/MM/yyyy').format(a.expiraEm!)}' : ''}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          const SizedBox(height: 16),

          // ---- Grátis ----
          _planoCard(
            titulo: 'Grátis',
            preco: 'R\$ 0',
            sub: '1 aluno • sem prazo para acabar',
            destaque: false,
            botao: a.planoEfetivo == PlanoTipo.gratis && !a.emTeste ? 'Plano atual' : null,
            onTap: () => context.go('/personal'),
          ),
          const SizedBox(height: 12),

          // ---- Entrada ----
          _planoCard(
            titulo: 'Entrada',
            preco: 'R\$ 10,90',
            sub: 'até 3 alunos • por mês',
            destaque: false,
            botao: a.planoEfetivo == PlanoTipo.entrada ? 'Plano atual' : 'Assinar Entrada',
            onTap: a.planoEfetivo == PlanoTipo.entrada || _loading ? null : () => _assinar(PlanoTipo.entrada, 30),
          ),
          const SizedBox(height: 12),

          // ---- Ilimitado ----
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF59E0B), width: 2),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('Ilimitado', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFFF59E0B), borderRadius: BorderRadius.circular(8)), child: const Text('MAIS POPULAR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black))),
              ]),
              const Text('Alunos ilimitados', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < _periodos.length; i++)
                  ChoiceChip(
                    label: Text(_periodos[i].$1),
                    selected: _periodo == i,
                    onSelected: (_) => setState(() => _periodo = i),
                    selectedColor: const Color(0xFFF59E0B),
                    labelStyle: TextStyle(color: _periodo == i ? Colors.black : Colors.white70),
                  ),
              ]),
              const SizedBox(height: 12),
              Text(_periodos[_periodo].$2, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              Text(_periodos[_periodo].$3, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: a.planoEfetivo == PlanoTipo.ilimitado || _loading ? null : () => _assinar(PlanoTipo.ilimitado, _periodos[_periodo].$4),
                icon: const Icon(Icons.lock_open),
                label: Text(a.planoEfetivo == PlanoTipo.ilimitado ? 'Plano atual' : (_loading ? 'Ativando...' : 'Assinar Ilimitado')),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: const Color(0xFFF59E0B)),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          const Text('✓ 10 dias de teste grátis, sem cadastrar cartão.\n✓ Cancele quando quiser. Pagamento processado pela Google Play / App Store.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11)),
          const SizedBox(height: 4),
          TextButton(onPressed: () => context.go('/personal'), child: const Text('Continuar no plano grátis', style: TextStyle(color: Colors.white70))),
          if (PagamentoService.configurado)
            TextButton(onPressed: _restaurar, child: const Text('Restaurar compra', style: TextStyle(color: Colors.white38))),
        ]),
      ),
    );
  }

  Widget _planoCard({
    required String titulo,
    required String preco,
    required String sub,
    required bool destaque,
    required String? botao,
    required VoidCallback? onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: destaque ? const Color(0xFFF59E0B) : Colors.white24),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(titulo, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
          Text(preco, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 4),
        Text(sub, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        if (botao != null) ...[
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: FilledButton.tonal(onPressed: onTap, child: Text(botao))),
        ],
      ]),
    );
  }
}
