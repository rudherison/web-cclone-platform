# WEB-CCLONE Platform

Distribuição Docker do WEB-CCLONE. A imagem combina o servidor Duplicati
oficial do fork `web-cclone-core` com a interface Angular do fork
`web-cclone-ui`.

Esta versão é uma distribuição de referência, não uma versão de produção.
Ela ainda não possui o branding WEB-CCLONE, autenticação adicional, agentes,
VPN, Proxmox, Hyper-V ou bare-metal.

## Estrutura

```text
/srv/cclone/       banco e configuração do servidor
/srv/Backup/       destino local de backup
```

Os diretórios devem ser pontos de montagem ou storage independentes do disco
do sistema. O mesmo disco físico não protege contra falha física do disco.

## Preparação

No Debian 13:

```sh
sudo mkdir -p /srv/cclone /srv/Backup
sudo chmod 700 /srv/cclone
sudo chmod 750 /srv/Backup
sudo chown -R 1000:1000 /srv/cclone /srv/Backup
```

Copie `.env.example` para `.env` e ajuste os caminhos e UID/GID:

```env
DATA_HOST_PATH=/srv/cclone
BACKUP_HOST_PATH=/srv/Backup
RUN_UID=1000
RUN_GID=1000
WEBSERVICE_PASSWORD_FILE=./secrets/webservice_password
```

Crie a senha da interface:

```sh
openssl rand -base64 48 > secrets/webservice_password
chmod 600 secrets/webservice_password
```

Guarde uma cópia segura dessa senha. Ela é usada para autenticar a interface
web e não deve ser compartilhada com o navegador ou com os agentes.

## Executar

```sh
docker compose up --build -d
docker compose ps
curl http://127.0.0.1:8200/
```

A interface fica disponível em:

```text
http://127.0.0.1:8200/
```

O Compose publica somente o loopback. Para acesso remoto, use túnel SSH ou
VPN. Não publique a porta diretamente na internet sem TLS e autenticação
revisada.

Para o procedimento completo, consulte:

- [Implantação, instalação e uso](./INSTALACAO_USO.md)
- [Servidor central no datacenter](./README_CENTRAL.md)
- [Arquitetura do MVP com agentes](./WEB-CCLONE_CENTRAL_AGENTES.md)

## Segurança

- O servidor usa HTTPS desabilitado dentro do container porque o bind é
  somente loopback. Para acesso remoto, termine TLS em um proxy reverso.
- A senha é injetada pelo Docker Secret e não aparece no comando do servidor.
- O banco e a configuração ficam em `/srv/cclone`.
- O destino local fica em `/srv/Backup`.
- Faça backup do diretório `/srv/cclone` e mantenha uma cópia externa da senha.
- Não use o servidor como unidade de armazenamento única.

## Limites

- O branding WEB-CCLONE ainda não foi aplicado.
- A interface usa o frontend oficial do Duplicati.
- Não há agentes, VPN, Proxmox, Hyper-V, Citrix ou bare-metal.
- A autenticação é a do Duplicati e deve ser revista antes de produção.
- O build combina os diretórios locais `web-cclone-core` e `web-cclone-ui`.
