#!/usr/bin/env bash
# Constrói as duas imagens Docker do webBudget a partir do código-fonte do monorepo:
#   - server: imagem Spring Boot por Cloud Native Buildpacks (via Gradle)
#   - client: SPA Vue servida pelo nginx (via docker build)
#
# Pré-requisitos: Git, Docker ligado (o build do server gera o jOOQ num Postgres do Testcontainers) e um JDK 25 para o Gradle wrapper.
#
# Variáveis (no ambiente ou no .env desta pasta):
#   WEBBUDGET_REF     branch ou tag do monorepo a baixar (padrão: main); também é a versão mostrada no menu lateral
#   WEBBUDGET_SOURCE  caminho de um clone local do monorepo; quando informado, nada é baixado e esse código é usado como está
#
# Uso: ./build-from-source/build.sh (ou: cd build-from-source && ./build.sh)
set -euo pipefail

if [ -n "${WEBBUDGET_SOURCE:-}" ] && [ -d "$WEBBUDGET_SOURCE" ]; then
    WEBBUDGET_SOURCE="$(cd "$WEBBUDGET_SOURCE" && pwd)"
fi

cd "$(dirname "$0")"

ler_env() {
    [ -f .env ] || return 0
    local valor
    valor="$(sed -n -e 's/\r$//' -e "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*//p" .env | tail -n 1)"
    case "$valor" in
        \"*) valor="${valor#\"}"; valor="${valor%%\"*}" ;;
        \'*) valor="${valor#\'}"; valor="${valor%%\'*}" ;;
        *) valor="${valor%%[[:space:]]#*}"; valor="${valor%"${valor##*[![:space:]]}"}" ;;
    esac
    printf '%s' "$valor"
}

definir() {
    local valor
    if [ -z "${!1:-}" ]; then
        valor="$(ler_env "$1")"
        printf -v "$1" '%s' "$valor"
    fi
}

definir SERVER_IMAGE_TAG
definir CLIENT_IMAGE_TAG
definir WEBBUDGET_REF
definir WEBBUDGET_SOURCE
definir WEB_PORT

SERVER_IMAGE_TAG="${SERVER_IMAGE_TAG:-latest}"
CLIENT_IMAGE_TAG="${CLIENT_IMAGE_TAG:-latest}"
WEBBUDGET_REF="${WEBBUDGET_REF:-}"
WEBBUDGET_SOURCE="${WEBBUDGET_SOURCE:-}"
WEB_PORT="${WEB_PORT:-8080}"
MONOREPO_URL="https://github.com/web-budget/monorepo.git"

faltando=()

if [ -z "$WEBBUDGET_SOURCE" ] && ! command -v git >/dev/null 2>&1; then
    faltando+=("Git não encontrado: instale o Git para baixar o código do webBudget.")
fi

if ! command -v docker >/dev/null 2>&1; then
    faltando+=("Docker não encontrado: instale o Docker e deixe-o ligado.")
elif ! docker info >/dev/null 2>&1; then
    faltando+=("Docker desligado: ligue o Docker antes de construir as imagens.")
fi

java_bin="java"
if [ -n "${JAVA_HOME:-}" ]; then
    java_bin="$JAVA_HOME/bin/java"
fi
if [ -n "${JAVA_HOME:-}" ] && ! command -v "$java_bin" >/dev/null 2>&1; then
    faltando+=("JAVA_HOME ($JAVA_HOME) não tem bin/java: aponte-o para um JDK 25 ou apague a variável.")
elif ! command -v "$java_bin" >/dev/null 2>&1; then
    faltando+=("JDK não encontrado: instale um JDK 25 e deixe o java no PATH ou no JAVA_HOME.")
else
    java_major="$("$java_bin" -version 2>&1 | awk -F'"' '/version/ {print $2; exit}' | cut -d. -f1)"
    if ! [ "${java_major:-0}" -ge 25 ] 2>/dev/null; then
        faltando+=("JDK ${java_major:-desconhecido} encontrado, mas o Gradle wrapper do server precisa de um JDK 25.")
    fi
fi

if [ -n "$WEBBUDGET_SOURCE" ] && { [ ! -d "$WEBBUDGET_SOURCE/server" ] || [ ! -d "$WEBBUDGET_SOURCE/client" ]; }; then
    faltando+=("WEBBUDGET_SOURCE ($WEBBUDGET_SOURCE) não é um clone do monorepo: faltam as pastas server/ e client/.")
fi

if [ "${#faltando[@]}" -gt 0 ]; then
    echo "Não dá para construir ainda:" >&2
    for item in "${faltando[@]}"; do
        echo "  - $item" >&2
    done
    exit 1
fi

if [ -n "$WEBBUDGET_SOURCE" ]; then
    codigo="$WEBBUDGET_SOURCE"
    versao="${WEBBUDGET_REF:-local}"
    echo "==> Usando o código local em $codigo"
else
    versao="${WEBBUDGET_REF:-main}"
    codigo=".source"
    echo "==> Baixando o monorepo ($versao) em build-from-source/.source"
    rm -rf .source
    git clone --depth 1 --branch "$versao" "$MONOREPO_URL" .source || {
        echo "Não foi possível baixar a branch ou tag '$versao' de $MONOREPO_URL." >&2
        exit 1
    }
fi

echo "==> Construindo a imagem do server (Gradle bootBuildImage) -> webbudget/server:${SERVER_IMAGE_TAG}"
( cd "$codigo/server" && ./gradlew bootBuildImage --imageName="webbudget/server:${SERVER_IMAGE_TAG}" )

echo "==> Construindo a imagem do client (docker build) -> webbudget/client:${CLIENT_IMAGE_TAG}"
docker build -t "webbudget/client:${CLIENT_IMAGE_TAG}" --build-arg "VITE_APP_VERSION=${versao}" "$codigo/client"

echo
echo "Pronto. Imagens:"
echo "  webbudget/server:${SERVER_IMAGE_TAG}"
echo "  webbudget/client:${CLIENT_IMAGE_TAG}"
echo
echo "Próximo passo: docker compose up -d   (a partir desta pasta, build-from-source/; depois abra http://localhost:${WEB_PORT})"
