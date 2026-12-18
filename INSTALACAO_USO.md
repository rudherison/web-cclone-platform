# WEB-CCLONE — implantação, instalação e uso

Este guia explica como instalar e operar a distribuição Docker do
WEB-CCLONE em Debian 13.

## 1. Antes de começar

Você precisa de:

- servidor Debian 13;
- acesso administrativo (`sudo`);
- Docker Engine e Docker Compose v2;
- uma partição ou storage para `/srv/Backup`;
- uma partição ou storage separado para `/srv/cclone`;
- uma cópia segura da senha do servidor;
- acesso à rede do servidor por SSH, túnel SSH ou VPN.

Não publique a porta do WEB-CCLONE diretamente na internet. A versão atual
escuta somente no loopback do servidor e deve ser acessada por túnel SSH,
VPN ou proxy reverso com TLS.

## 2. Estrutura recomendada

```text
/srv/cclone/       banco, configuração e estado do servidor
/srv/Backup/       repositórios e arquivos de backup
```

Os dois diretórios devem ser montados em arquivosystems separados do disco
do sistema. Para proteção contra falha física, use storage ou disco separado
para `/srv/Backup`.

Confirme os pontos de montagem:

```bash
findmnt -T /srv/cclone
findmnt -T /srv/Backup
```

Se os diretórios estiverem no mesmo filesystem, eles não oferecem isolamento
contra falha do disco.

## 3. Instalar Docker no Debian 13

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl

sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg \
  | sudo tee /etc/apt/keyrings/docker.asc >/dev/null
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

sudo apt-get update
sudo apt-get install -y \
  docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin

sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"
```

Faça logout e login novamente antes de usar Docker sem `sudo`.

Confirme:

```bash
docker version
docker compose version
docker run --rm hello-world
```

## 4. Criar os diretórios

```bash
sudo mkdir -p /srv/cclone /srv/Backup
sudo chmod 700 /srv/cclone
sudo chmod 750 /srv/Backup
sudo chown -R 1000:1000 /srv/cclone /srv/Backup
```

Se o servidor usar outro UID/GID, ajuste `RUN_UID` e `RUN_GID` no arquivo
`.env`. O usuário do container precisa ler as origens e escrever no destino.

## 5. Obter o projeto

Clone o repositório da distribuição:

```bash
cd /srv
sudo git clone https://github.com/rudherison/web-cclone-platform.git cclone
cd /srv/cclone
```

O repositório contém o Dockerfile e o Compose. Para instalar em outro
diretório, ajuste os caminhos do arquivo `.env`.

## 6. Configurar o ambiente

Crie o arquivo local:

```bash
cp .env.example .env
nano .env
```

Exemplo:

```env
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

Guarde uma cópia segura dessa senha. Ela é necessária para entrar na interface
e não deve ser enviada ao navegador ou colocada no repositório.

O arquivo `.env` e `secrets/*` não devem ser enviados ao Git.

## 7. Iniciar o sistema

```bash
docker compose up --build -d
docker compose ps
docker compose logs --tail=100 web-cclone
```

Verifique a saúde:

```bash
docker inspect --format '{{.State.Health.Status}}' \
  "$(docker compose ps -q web-cclone)"
```

O resultado esperado é `healthy`.

## 8. Acessar a interface

A porta é publicada somente no loopback do servidor:

```text
http://127.0.0.1:8200/
```

Em seu computador, crie um túnel SSH:

```bash
ssh -L 8200:127.0.0.1:8200 usuario@ip-do-servidor
```

Depois abra:

```text
http://127.0.0.1:8200/
```

Use a senha criada em `secrets/webservice_password`.

Para acesso remoto permanente, use VPN ou proxy reverso com TLS. Não exponha
diretamente a porta 8200 na internet.

## 9. Criar o primeiro backup

No navegador:

1. Entre na interface.
2. Abra **Add backup** ou o fluxo equivalente de criação de job.
3. Informe um nome.
4. Selecione a origem:
   - arquivos ou pastas locais do servidor; ou
   - caminho montado no servidor.
5. Selecione o destino:
   - `file:///srv/Backup` para o storage local; ou
   - um backend remoto suportado pelo Duplicati.
6. Configure criptografia e uma senha forte do repositório.
7. Configure a agenda.
8. Configure a retenção.
9. Execute uma cópia manual.
10. Aguarde o status final.

Não confunda a senha da interface com a senha do repositório de backup. São
senhas diferentes:

- senha da interface: entra no painel;
- senha do repositório: criptografa e abre os dados do backup.

Guarde ambas em local seguro e separado.

## 10. Testar uma restauração

Antes de confiar no backup:

1. Abra o job.
2. Escolha **Restore**.
3. Selecione uma versão anterior.
4. Escolha uma pasta temporária para restaurar.
5. Execute a restauração.
6. Compare o arquivo restaurado com o original.
7. Registre a data, duração e resultado.

Faça testes de restauração periódicos. Um backup sem restauração testada não
deve ser considerado recuperável.

## 11. Agendas e retenção

Use agendas claras e confirme o fuso horário do servidor:

```bash
timedatectl
```

Exemplos:

- diária: `02:00`;
- semanal: dia específico da semana;
- mensal: dia específico do mês.

A retenção deve ser definida por política, por exemplo:

- 7 dias de backups diários;
- 4 semanas;
- 12 meses.

Não configure retenção destrutiva antes de testar uma restauração.

## 12. Atualizar

Antes de atualizar:

1. Faça cópia do diretório `/srv/cclone`.
2. Guarde a senha da interface e a senha do repositório.
3. Faça uma restauração de teste.
4. Observe a versão atual.

Atualize o repositório:

```bash
git pull --ff-only
docker compose pull
docker compose up --build -d
docker compose ps
docker compose logs --tail=100 web-cclone
```

Não atualize o código diretamente no servidor sem registrar a versão Git.

## 13. Backup do próprio sistema

Faça cópia externa do diretório `/srv/cclone`, pois ele contém:

- banco do servidor;
- configurações;
- histórico;
- identificadores de jobs;
- estado do sistema.

O volume `/srv/Backup` contém os dados protegidos, mas perder `/srv/cclone`
pode impedir o gerenciamento ou o mapeamento do histórico.

O backup do sistema WEB-CCLONE deve ser armazenado em outro dispositivo.

## 14. Solução de problemas

### Container não inicia

```bash
docker compose ps
docker compose logs --tail=200 web-cclone
```

### O healthcheck está indisponível

```bash
docker inspect "$(docker compose ps -q web-cclone)"
curl http://127.0.0.1:8200/
```

### Permissão negada em `/srv/cclone` ou `/srv/Backup`

Confirme o UID/GID:

```bash
id
stat -c '%u:%g %a %n' /srv/cclone /srv/Backup
```

Ajuste `RUN_UID`, `RUN_GID` e os proprietários dos diretórios.

### Não consigo acessar pela interface

Confirme o túnel:

```bash
ssh -N -L 8200:127.0.0.1:8200 usuario@ip-do-servidor
```

Depois acesse `http://127.0.0.1:8200/`.

### Senha incorreta

O arquivo de senha é:

```text
secrets/webservice_password
```

Altere o conteúdo do arquivo e recrie o container:

```bash
docker compose down
docker compose up --build -d
```

Não coloque a senha em variáveis visíveis no comando `docker inspect`.

## 15. Limites atuais

Esta distribuição é uma referência e ainda não possui:

- branding WEB-CCLONE;
- interface própria;
- agentes remotos;
- VPN configurada;
- integração com Proxmox, Hyper-V ou Citrix;
- recuperação bare-metal;
- alertas por Telegram ou WhatsApp;
- autenticação avançada e RBAC;
- TLS interno;
- instalação automática por pacote `.deb`.

Use somente em ambiente de teste até concluir os testes de restauração,
segurança, atualização e recuperação.
