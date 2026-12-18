# WEB-CCLONE Central e agentes — arquitetura do MVP

## Objetivo

Criar um servidor central no datacenter e agentes para Windows/Linux que
protegem arquivos e pastas em servidores e computadores remotos.

Fluxo:

```text
Cliente Windows/Linux
  -> agente local
  -> TLS/HTTPS
  -> DNS webcclone.cloudserv.com.br
  -> servidor central no datacenter
  -> storage local/NAS/cloud
```

O agente não deve depender de VPN para funcionar, mas pode usar VPN como
camada adicional. O canal de controle e os dados devem ser protegidos por TLS.

## Componentes

### Servidor central

- servidor Duplicati/fork WEB-CCLONE;
- Caddy ou proxy reverso com TLS;
- DNS público;
- banco/configuração em `/srv/cclone`;
- storage em `/srv/Backup` ou backend remoto;
- API de enrolamento;
- dashboard e histórico;
- filas de tarefas;
- política de retenção;
- alertas.

### Agente Windows/Linux

- serviço instalado no cliente;
- interface local simples;
- enrolamento com token de uso único;
- certificado/chave por agente;
- lista de pastas;
- exclusões;
- agenda;
- retenção;
- limite de banda;
- fila local;
- relatório de status;
- restauração granular.

## Enrolamento

O usuário informa no agente:

- URL do servidor;
- token de enrolamento;
- nome do computador;
- senha local opcional;
- pastas a proteger.

O fluxo:

1. O agente gera um par de chaves.
2. O agente envia o token e a chave pública ao servidor.
3. O servidor valida o token de uso único.
4. O servidor cria o agente e devolve certificado, chave de sessão e endereço
   de controle.
5. O agente grava a configuração protegida no dispositivo.
6. O agente inicia o canal de controle.
7. O servidor mostra o agente como online.

Tokens vencidos ou reutilizados devem ser rejeitados. A revogação do agente
deve impedir novas conexões.

## Segurança

- HTTPS obrigatório no servidor.
- Certificado válido no DNS.
- mTLS ou chave por agente, quando o protocolo permitir.
- Token de enrolamento de uso único.
- Senha da interface separada da senha do repositório.
- Chaves privadas guardadas no agente.
- Nenhuma chave privada enviada ao navegador.
- Nenhuma credencial em logs.
- Revogação e rotação de certificado.
- RBAC no painel.
- Auditoria de ações.
- Proteção contra replay e mensagens antigas.
- Relógio sincronizado.

## Controle de banda

O agente deve permitir:

- limite de upload;
- limite de download;
- janela de operação;
- pausa automática;
- prioridade por job;
- controle de concorrência;
- relatório de taxa atual e média.

No Duplicati, o engine já possui atualização de velocidades de throttle por
tarefa. O MVP deve expor essa função na interface do agente e no painel
central.

## Relatórios

Cada execução deve registrar:

- agente;
- job;
- início/fim;
- duração;
- origem;
- destino;
- bytes lidos;
- bytes enviados;
- taxa média;
- arquivos processados;
- erros;
- snapshot/versão;
- integridade;
- próxima execução.

O painel deve mostrar:

- agentes online/offline;
- últimos resultados;
- falhas;
- espaço usado;
- crescimento;
- taxa de sucesso;
- alertas.

Notificações iniciais:

- e-mail;
- webhook;
- Telegram ou WhatsApp em fase posterior.

## Fila local

O agente deve manter uma fila local para:

- servidor indisponível;
- internet temporariamente fora;
- limite de banda;
- tarefa em execução;
- reinício do agente.

O agente deve reconciliar tarefas pendentes ao reconectar. A mesma tarefa não
pode executar duas vezes simultaneamente.

## Modos de operação

### 1. Agente com storage central

O agente cria o backup e envia para o servidor central. O servidor mantém o
storage e o histórico.

### 2. Agente com storage local

O agente salva em storage local ou NAS e envia metadados ao servidor. Essa
opção exige conexão direta ao storage e deve ser autorizada por política.

### 3. Agente por VPN

O agente usa VPN como transporte adicional. O servidor não deve receber a
chave privada da VPN. Cada agente recebe perfil e certificado próprios.

## MVP recomendado

### Fase A — servidor central

- HTTPS no DNS;
- `/srv/cclone` e `/srv/Backup`;
- login;
- dashboard mínimo;
- jobs de arquivo;
- histórico;
- restauração.

### Fase B — agente Linux

- serviço systemd;
- enrolamento;
- pastas;
- agenda;
- retenção;
- limite de banda;
- fila local;
- relatório.

### Fase C — agente Windows

- serviço Windows;
- enrolamento;
- interface local;
- VSS para arquivos abertos;
- pastas;
- agenda;
- limite de banda;
- relatório.

### Fase D — segurança e operação

- revogação;
- RBAC;
- auditoria;
- alertas;
- atualização assinada;
- testes de restauração;
- recuperação do servidor central.

## Critérios de aceite

O MVP será concluído quando:

1. Um agente Linux se enrola no servidor por DNS/TLS.
2. Um agente Windows se enrola no mesmo servidor.
3. O usuário seleciona pastas na interface do agente.
4. O servidor mostra status, agenda e último resultado.
5. O limite de banda é aplicado.
6. O agente continua a fila após uma queda de rede.
7. O servidor envia alertas em falha.
8. Um arquivo é restaurado em área isolada.
9. A chave do agente pode ser revogada.
10. O servidor é restaurado em ambiente separado.

## Limites

O agente oficial do Duplicati possui registro remoto, configuração criptografada
e controle remoto. Porém, o endpoint de registro do servidor central ainda
precisa ser implementado. Não use o agente oficial com `api.duplicati.com`
como substituto do seu servidor próprio.
