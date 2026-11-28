# webBudget docker

Instalação do [webBudget](https://github.com/web-budget/monorepo) v4 com Docker: o `compose.yaml` sobe o Postgres, o server e o client a partir das imagens publicadas no `ghcr.io` (`ghcr.io/web-budget/server` e `ghcr.io/web-budget/client`), e os scripts de backup gravam o banco em arquivos `.sql`.

A versão 3 continua disponível na tag [`v3`](https://github.com/web-budget/docker/tree/v3).

## Instalação

1. Copie o `example.env` para `.env` e ajuste o que precisar. Para guardar a senha do servidor de e-mail, gere a `MAIL_ENCRYPTION_KEY` (o comando está no `example.env`).
2. Em `WEBBUDGET_VERSION`, informe a tag de uma release (`v4.0.0-rc1`, por exemplo). A tag `latest` só existe a partir do `v4.0.0`.
3. Suba a instalação:

   ```shell
   docker compose up -d
   ```

4. Abra `http://localhost:8080`.

O servidor de e-mail é configurado na tela Configurações → E-mail, depois do primeiro acesso do administrador. A senha do SMTP só pode ser salva com a `MAIL_ENCRYPTION_KEY` definida no `.env`, e perder ou trocar a chave obriga a digitar a senha do SMTP de novo na tela.

O usuário inicial é `admin@webbudget.com.br`. No primeiro acesso, a senha é a de `ADMIN_DEFAULT_PASSWORD`, quando definida no `.env`; sem ela, o server gera uma senha aleatória e a escreve só no log:

```shell
docker logs webbudget-server
```

## Compilar do código

Para rodar a `main` ainda não lançada, ou uma tag sem imagem publicada, construa as imagens a partir do código do monorepo. Os pré-requisitos são o Git, o Docker ligado (o build do server gera o jOOQ num Postgres do Testcontainers) e um JDK 25 para o Gradle wrapper. Sem algum deles, o script para no começo dizendo o que falta.

1. Copie o `build-from-source/example.env` para `build-from-source/.env` se quiser mudar algo (as variáveis abaixo, as portas ou a `MAIL_ENCRYPTION_KEY`).
2. Construa as imagens `webbudget/server` e `webbudget/client`:

   ```shell
   ./build-from-source/build.sh
   ```

   No PowerShell, use `./build-from-source/build.ps1` (se a política de execução do Windows PowerShell bloquear o script, rode `powershell -ExecutionPolicy Bypass -File ./build-from-source/build.ps1`).
3. Suba a instalação a partir da pasta `build-from-source/`:

   ```shell
   cd build-from-source
   docker compose up -d
   ```

Duas variáveis, no `.env` da pasta ou no ambiente, escolhem o código:

- `WEBBUDGET_REF`: branch ou tag do monorepo a baixar (`main` por padrão, ou `v4.0.0-rc1`, por exemplo). O script baixa o monorepo em `build-from-source/.source/`, apagando o download anterior, e o nome vira a versão mostrada no menu lateral.
- `WEBBUDGET_SOURCE`: caminho de um clone local do monorepo. Com ele, nada é baixado e o código vai como está, com as suas mudanças locais. Um caminho relativo, quando vem do ambiente, vale a partir de onde você roda o script; quando vem do `.env`, vale a partir de `build-from-source/`.

O `compose.yaml` desta pasta usa os mesmos nomes de projeto, de containers e de volume do `compose.yaml` da raiz. Não suba os dois ao mesmo tempo no mesmo Docker: o segundo troca os containers do primeiro e passa a usar o mesmo banco.

## Backup

```shell
./backup.sh
./backup.sh --full
```

O padrão grava só os dados, e o `--full` grava também o schema. Os arquivos saem em `backups/`. No PowerShell, use `./backup.ps1` com os mesmos parâmetros.

## Dados de exemplo

Os scripts de `sample-data/` do monorepo carregam um cadastro inicial (centros de custo e classificações) e rodam contra esta instalação, porque o container do Postgres se chama `webbudget-postgres`. Veja a página [Sample data](https://github.com/web-budget/monorepo/wiki/Sample-data) da wiki.

## Documentação

A documentação completa fica na wiki do monorepo, na página [Instalação com Docker](https://github.com/web-budget/monorepo/wiki/Instalacao-com-Docker).

## Licença

Veja o arquivo [LICENSE](LICENSE).
