# Hospedar no Hetzner (VPS próprio)

Guia para rodar o GS Personal Pro no seu subdomínio usando um servidor
Hetzner (bem mais barato que plataformas por uso no longo prazo).

## Custos (aproximados, confira no site da Hetzner)
- Servidor **CX22** (2 vCPU, 4 GB RAM, 40 GB SSD): **~€ 4,15/mês** (~R$ 23/mês)
- Cobrança por hora: se desligar, para de contar (teste barato)
- Tráfego alto incluído (20 TB/mês) — sobra para este app

## 1. Criar o servidor
1. Crie a conta em https://www.hetzner.com/cloud
2. **+ Add Server** → Location: **Ashburn, EUA** (menor latência p/ Brasil)
3. Image: **Ubuntu 24.04** → Type: **Shared vCPU → CX22**
4. SSH Key: adicione a sua (ou use login por senha/root)
5. Networking: marque **IPv4** (anote o IP). Desmarque IPv6 se não for usar.
6. **Create & Buy Now**

## 2. Apontar o DNS do seu subdomínio
No painel onde seu domínio está registrado (`gssolucoesdigitaisapp.com.br`):
1. **REMOVA** o registro CNAME `gspersonalpro` que apontava para o Railway
   (CNAME e registro A não podem coexistir no mesmo nome)
2. Crie um registro **A**:
   - Nome/Host: `gspersonalpro`
   - Valor: `IP-do-seu-servidor-Hetzner`
   - TTL: 3600 (ou automático)
3. Aguarde propagar (geralmente minutos)

> O registro TXT `_railway-verify` pode ser apagado (era só do Railway).

## 3. Instalar o Docker no servidor
Conecte via SSH (`ssh root@SEU-IP`) e rode:
```bash
apt update && apt upgrade -y
curl -fsSL https://get.docker.com | sh
docker --version
```

## 4. Subir o app
```bash
# Baixa o código (já está no GitHub)
apt install -y git
git clone https://github.com/gersondahora1993-sketch/gs-personal-pro.git
cd gs-personal-pro

# Compila e sobe (primeira vez leva ~10 min)
docker compose up -d --build

# Acompanhar o build:
docker compose logs -f app
```

> **Servidor DEDICADO** (nada mais nas portas 80/443): o comando acima
> já sobe tudo com HTTPS automático.
>
> **Servidor COMPARTILHADO** (já tem outro Caddy/nginx/Apache rodando,
> como neste caso): suba **só o app** e use o proxy reverso existente:
> ```bash
> docker compose up -d --build app
> ```
> O app fica em `http://127.0.0.1:8080`. No Caddy do host, adicione:
> ```
> gspersonalpro.gssolucoesdigitaisapp.com.br {
>     reverse_proxy 127.0.0.1:8080
> }
> ```
> e recarregue: `sudo systemctl reload caddy`. O HTTPS é emitido
> automaticamente.

O **Caddy gera o certificado HTTPS sozinho** (Let's Encrypt). Depois de
pronto, acesse: **https://gspersonalpro.gssolucoesdigitaisapp.com.br**

## 5. Atualizar o app (novas versões)
```bash
cd gs-personal-pro
git pull
docker compose up -d --build
```

## 6. Firewall (recomendado)
No painel Hetzner → **Firewalls** → crie um liberando apenas:
- `22/tcp` (SSH — ideal: só o seu IP)
- `80/tcp` e `443/tcp` (site — todo mundo)
E anexe ao servidor. Ou via UFW no servidor:
```bash
ufw allow 22 && ufw allow 80 && ufw allow 443 && ufw enable
```

## Observações
- O **banco de dados continua no Firebase** (grátis) — o VPS serve só o app.
- Backup: o Hetzner oferece snapshots pagos; os dados reais estão no
  Firebase + no GitHub, então o servidor pode ser recriado a qualquer hora.
- Se o domínio ainda não abrir com HTTPS, aguarde o DNS propagar e veja
  os logs: `docker compose logs caddy`.
