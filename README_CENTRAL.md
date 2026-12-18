# WEB-CCLONE Central — servidor no datacenter

Esta distribuição mantém o servidor WEB-CCLONE no datacenter, com HTTPS
automático, storage externo e uma interface pública controlada pelo DNS.

## Estrutura

```text
/srv/cclone/       banco e configuração do servidor
/srv/Backup/       storage local ou ponto de montagem de backup
DNS                webcclone.cloudserv.com.br
HTTPS             porta 443
```

O servidor WEB-CCLONE fica na rede interna do Compose. O Caddy é o único
container que publica portas 80/443 e termina TLS.

## Pré-requisitos

- Debian 13 ou outro Linux compatível com Docker.
- Docker Engine e Docker Compose v2.
- DNS `webcclone.cloudserv.com.br` apontando para o IP público.
- Portas 80 e 443 liberadas.
- `/srv/cclone` e `/srv/Backup` montados em storage adequado.
- Email válido para emissão do certificado ACME.

Para uma segunda cópia fora do servidor, monte um NAS ou configure um backend
remoto suportado pelo Duplicati. O storage `/srv/Backup` não substitui uma
cópia externa.

## Preparação

```bash
sudo mkdir -p /srv/cclone /srv/Backup
sudo chmod 700 /srv/cclone
sudo chmod 750 /srv/Backup
sudo chown -R 1000:1000 /srv/cclone /srv/Backup

cp .env.central.example .env
nano .env
```

Exemplo:

```env
WEBCCLONE_DOMAIN=webcclone.cloudserv.com.br
ACME_EMAIL=admin@cloudserv.com.br
DATA_HOST_PATH=/srv/cclone
BACKUP_HOST_PATH=/srv/Backup
RUN_UID=1000
RUN_GID=1000
WEBSERVICE_PASSWORD_FILE=./secrets/webservice_password
```

Crie a senha da interface:

```bash
mkdir -p secrets
openssl rand -base64 48 > secrets/webservice_password
chmod 600 secrets/webservice_password
```

## Iniciar

```bash
docker compose -f docker-compose.central.yml up --build -d
docker compose -f docker-compose.central.yml ps
docker compose -f docker-compose.central.yml logs --tail=100
```

Teste:

```bash
curl -I https://webcclone.cloudserv.com.br/
```

O Caddy emitirá o certificado automaticamente após o DNS apontar para o
servidor e as portas 80/443 estiverem alcançáveis.

## Storage

O volume `/srv/Backup` é o destino local. A interface Duplicati também pode
usar destinos suportados pelo projeto: SFTP, SMB, NAS, S3, WebDAV, Azure,
Google Drive, OneDrive e outros, conforme os módulos disponíveis.

Antes de usar um backend:

1. teste a conexão;
2. teste uma restauração;
3. confirme retenção e espaço;
4. mantenha uma cópia externa;
5. não coloque credenciais no repositório.

## Segurança

- A porta 8200 não é publicada no host.
- Caddy termina TLS na porta 443.
- O servidor usa HTTPS interno desabilitado.
- O DNS deve apontar para o IP público do datacenter.
- A senha da interface é um Docker Secret.
- O banco/configuração fica em `/srv/cclone`.
- O `/srv/cclone` deve ter permissões restritas e backup externo.
- Configure firewall somente para 80, 443 e administração SSH.

## Limites

Esta versão cria o servidor central, mas ainda não cria:

- enrolamento de agentes;
- aplicação Windows/Linux;
- controle de banda por agente;
- fila local;
- relatório central;
- VPN;
- recuperação bare-metal;
- Proxmox, Hyper-V ou Citrix.

Esses itens estão definidos no documento
[WEB-CCLONE Central e agentes](./WEB-CCLONE_CENTRAL_AGENTES.md).
