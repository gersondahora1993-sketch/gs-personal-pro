# GS Personal Pro — Pronto para usar

App Flutter para Personal / Instrutor: Android, iPhone e Computador (Windows).

## O que já funciona (100% offline)
- Login com 2 perfis: Personal e Aluno (mesmo app)
- Dashboard: alunos ativos, mensalidades pendentes, treinos semana, avaliações pendentes, faturamento mensal, gráficos evolução + inadimplentes
- Alunos: cadastro completo (nome, telefone, foto galeria/câmera, peso, altura, objetivo, restrições, observações, ativo, autoriza fotos), busca, detalhe com treinos / avaliações / pagamentos / fotos / avisos
- Treinos A,B,C,D,E: criar por aluno, adicionar exercícios da biblioteca com imagem, séries/reps/intervalo/carga, duplicar para outro aluno, marcar execução + registrar carga atual
- Biblioteca: 8 exercícios com foto e descrição
- Avaliações: peso, altura, IMC automático + classificação, cintura, abdômen, braço, coxa, fotos locais, histórico + gráfico + comparativo
- Financeiro: lançar mensalidade, dar baixa, inadimplência, relatório PDF (botão Exportar), lembretes
- Área aluno: meus treinos, executar (check + carga), evolução peso, avaliações, mensalidades, avisos do personal
- Persistência local automática (SharedPreferences JSON) — fecha e abre sem perder dados

## Como rodar
```
cd gs_personal_pro
flutter pub get
flutter run -d windows
flutter run -d chrome
flutter run  // celular plugado
```

## Instaladores
- Windows: `build\windows\x64\runner\Release\gs_personal_pro.exe`
- Android: `build\app\outputs\flutter-apk\app-release.apk` (instale no celular, aceite fontes desconhecidas)
- iPhone: precisa de Mac com Xcode: `flutter build ipa`

## Próxima fase (nuvem, opcional)
Código já separado em `lib/data/mock_db.dart` + `lib/data/store.dart`.
Para multi-celular/Cloud:
1. `flutterfire configure` (cria FirebaseOptions com sua conta)
2. Trocar Store por Firestore + Storage (interfaces `toJson/fromJson` já prontas em `lib/models/models.dart`)
3. Auth: trocar `sessaoProvider` por FirebaseAuth

Sem Firebase o app já é 100% utilizável por 1 personal no próprio celular/PC.

## Pagamento / Assinatura

O app é **100% gratuito** — não há planos, assinaturas nem cobrança por loja de aplicativos (não usa RevenueCat nem compras in-app). Todos os recursos estão liberados para qualquer usuário.

A cobrança do serviço de personal é feita diretamente pelo personal, via **WhatsApp**:

- WhatsApp: +55 22 99787-0184
- Valor: R$ 39,90 por mês

Ao contratar, o personal libera o acesso/código de convite para o aluno dentro do app.

