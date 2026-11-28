# webBudget docker

Instalação do [webBudget](https://github.com/web-budget/monorepo) v4 com Docker: o `compose.yaml` sobe o Postgres, o server e o client a partir das imagens publicadas no `ghcr.io` (`ghcr.io/web-budget/server` e `ghcr.io/web-budget/client`), e os scripts de backup gravam o banco em arquivos `.sql`.

A versão 3 continua disponível na tag [`v3`](https://github.com/web-budget/docker/tree/v3).

## Instalação

1. Copie o `example.env` para `.env` e ajuste o que precisar (os dados do SMTP, por exemplo).
2. Em `WEBBUDGET_VERSION`, informe a tag de uma release (`v4.0.0-rc1`, por exemplo). A tag `latest` só existe a partir do `v4.0.0`.
3. Suba a instalação:

   ```shell
   docker compose up -d
   ```

4. Abra `http://localhost:8080`.

O usuário inicial é `admin@webbudget.com.br`. No primeiro acesso, a senha é a de `ADMIN_DEFAULT_PASSWORD`, quando definida no `.env`; sem ela, o server gera uma senha aleatória e a escreve só no log:

```shell
docker logs webbudget-server
```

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
