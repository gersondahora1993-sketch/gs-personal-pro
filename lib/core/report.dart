import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';

Future<void> gerarRelatorioFaturamento({
  required List<Pagamento> pagamentos,
  required List<Aluno> alunos,
}) async {
  String nome(String id) {
    try { return alunos.firstWhere((a) => a.id == id).nome; } catch (_) { return '?'; }
  }
  final recebidos = pagamentos.where((p) => p.pagoEm != null).fold<double>(0, (s, p) => s + p.valor);
  final aReceber = pagamentos.where((p) => p.pagoEm == null).fold<double>(0, (s, p) => s + p.valor);
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    build: (ctx) => [
      pw.Header(level: 0, child: pw.Text('GS Personal Pro — Relatório de Faturamento', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold))),
      pw.Text('Gerado em ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}'),
      pw.SizedBox(height: 12),
      pw.Row(children: [
        pw.Expanded(child: pw.Container(padding: const pw.EdgeInsets.all(12), decoration: pw.BoxDecoration(border: pw.Border.all()), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text('Recebido'), pw.Text('R\$ ${recebidos.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))]))),
        pw.SizedBox(width: 8),
        pw.Expanded(child: pw.Container(padding: const pw.EdgeInsets.all(12), decoration: pw.BoxDecoration(border: pw.Border.all()), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text('A receber'), pw.Text('R\$ ${aReceber.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))]))),
      ]),
      pw.SizedBox(height: 12),
      pw.TableHelper.fromTextArray(
        headers: ['Aluno', 'Valor', 'Vencimento', 'Status', 'Método'],
        data: [for (final p in pagamentos) [nome(p.alunoId), 'R\$ ${p.valor.toStringAsFixed(2)}', DateFormat('dd/MM/yyyy').format(p.vencimento), p.status.name, p.metodo]],
      ),
    ],
  ));
  await Printing.layoutPdf(onLayout: (f) async => doc.save());
}
