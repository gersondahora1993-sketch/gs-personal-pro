# Ativar Nuvem Firebase — 10 minutos

O app já funciona offline. Para sincronizar entre celular/PC e ter backup online:

## 1. Criar projeto (1x, no navegador)
1. Acesse https://console.firebase.google.com → Add project → nome `gs-personal-pro`
2. Authentication → Sign-in method → ative Email/Password
3. Firestore Database → Create database → Production → crie coleção inicial `personal/demo/alunos` (qualquer doc vazio)
4. Storage → Get started → Production
5. Após criar, abra `firestore.rules` deste repo no console (Firestore → Rules) e cole o conteúdo de `firestore.rules`. Publique. Faça o mesmo em Storage com `storage.rules`.

## 2. Ligar o app ao projeto (neste PC)
```powershell
cd C:\Users\gerso\gs_personal_pro
flutterfire configure --project gs-personal-pro --platforms android,windows
flutter pub get
flutter run -d windows   # deve logar "Firebase online"
```

Isso gera `lib/firebase_options.dart` e baixa `google-services.json`.
Depois disso o `bootstrapFirebase()` passa a conectar de verdade e o `CloudSync.enabled=true`.

## 3. Login do personal
- O login atual (botão Personal/Aluno) continua valendo offline.
- Para nuvem, crie o usuário no console (Authentication → Users → Add user, ex. personal@suaacademia.com) e use `signInEmail()` — a tela de login com email será ligada na próxima etapa após você confirmar o projeto.
- Cada UID tem pasta isolada: `personal/{uid}/...` (ver rules).

## 4. Sincronizar dados locais → nuvem
Após `flutterfire configure`, chame uma vez (já deixei `CloudSync.pushAll` pronto):
qualquer alteração em Alunos/Treinos/Avaliações/Pagamentos/Planos/Avisos já salva local; o push batch sobe tudo. Posso ligar o botão "Sincronizar agora" no Dashboard assim que você confirmar o project ID.

Sem executar o passo 2, o app segue 100% offline — nenhum erro, só loga "Firebase offline".
