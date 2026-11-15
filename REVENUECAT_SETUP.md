# Ativar pagamento real (RevenueCat)

O app já vem com o pagamento integrado via **RevenueCat**. Sem configurar, ele roda em
**modo simulado** (o botão "Assinar" libera na hora, para testes). Para cobrar de verdade,
siga os passos abaixo.

## 1. Criar conta no RevenueCat
1. Acesse https://app.revenuecat.com e crie uma conta (tem plano grátis).
2. Crie um **Project** → nome `gs-personal-pro`.

## 2. Conectar Google Play e App Store
No RevenueCat, em **Project Settings → Apps**:
- **Add an app** → selecione **Google Play** e **App Store**.
- No Google Play: será preciso a conta de desenvolvedor e o `service account JSON`
  (o próprio RevenueCat mostra o passo a passo de como gerar).
- Na App Store: informe o `bundle id` e os detalhes do contrato.

> Para Google Play você precisa do **Play Console** (US$ 25) e uma **conta de pagamentos**.
> Para App Store precisa do **Apple Developer Program** (US$ 99/ano) e do contrato "Paid Apps".

## 3. Criar os produtos (Entitlements + Products)
No RevenueCat:

**Entitlement** (o direito de acesso): criar `gs_pro`.

**Products** (com estes identificadores exatos — eles já estão no código em `lib/core/pagamento.dart`):
| Product ID | Tipo | Duração |
|---|---|---|
| `gs_entrada_mensal` | Assinatura | 1 mês |
| `gs_ilimitado_mensal` | Assinatura | 1 mês |
| `gs_ilimitado_trimestral` | Assinatura | 3 meses |
| `gs_ilimitado_semestral` | Assinatura | 6 meses |
| `gs_ilimitado_anual` | Assinatura | 1 ano |

Depois, em **Products → Attach** relacione cada produto ao entitlement `gs_pro`.

## 4. Criar a Offering
Em **Offerings**, crie a offering **"default"** e adicione os 5 packages acima.
(O app lê a offering "current/default".)

## 5. Pegar a chave pública (SDK key)
Em **Project Settings → API Keys**, copie a **Public SDK Key** (algo como
`appl_xxxxx`).

## 6. Rodar o app com a chave
```powershell
cd C:\Users\gerso\gs_personal_pro
flutter run -d android --dart-define=REVENUECAT_KEY=appl_XXXXX
```

Para o build de produção:
```powershell
flutter build apk --release --dart-define=REVENUECAT_KEY=appl_XXXXX
```

## Como o app se comporta
- **Com chave**: mostra os planos, o "Assinar" chama a loja (Google Play/App Store),
  valida via RevenueCat e libera o acesso. Botão "Restaurar compra" aparece.
- **Sem chave**: modo simulado (assina na hora, útil para testar o fluxo).

## Observações
- O teste grátis de 10 dias é controlado localmente (`lib/state/assinatura.dart`). Ao
  publicar, você pode usar o **free trial da própria loja** (Google/Apple) como
  alternativa e remover o teste local.
- O mapeamento de preços exibido na tela deve bater com o valor cadastrado na loja
  (as lojas exigem preço idêntico).
