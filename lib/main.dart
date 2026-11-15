import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app.dart';
import 'core/firebase_bootstrap.dart';
import 'core/pagamento.dart';
import 'data/cloud_sync.dart';
import 'data/store.dart';
import 'state/assinatura.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);
  await Store.load();
  final online = await bootstrapFirebase();
  CloudSync.enabled = online;
  await PagamentoService.inicializar();

  final container = ProviderContainer();
  await container.read(assinaturaProvider.notifier).carregar();

  runApp(UncontrolledProviderScope(container: container, child: const GSApp()));
}
