# webBudget docker

Instalação do [webBudget](https://github.com/web-budget/monorepo) com Docker Compose, a partir das imagens publicadas no `ghcr.io`.

| Arquivo | O que faz |
|---|---|
| `compose.yaml` | sobe o Postgres, o server e o client |
| `example.env` | a configuração, para copiar como `.env` |
| `build-from-source/` | constrói as imagens a partir do código do monorepo e sobe com elas |
| `backup.sh`, `backup.ps1` | gravam o banco em `backups/` |

O passo a passo está na wiki do monorepo:

- [Instalação com Docker](https://github.com/web-budget/monorepo/wiki/Instalacao-com-Docker)
- [Compilar a partir do código-fonte](https://github.com/web-budget/monorepo/wiki/Compilar-do-codigo-fonte)
- [Primeiro acesso](https://github.com/web-budget/monorepo/wiki/Primeiro-acesso)

## Licença

Veja o arquivo [LICENSE](LICENSE).
