#!/usr/bin/env bash
# Publica um APK já assinado como Release da etiqueta vN:
#   tool/publicar.sh v4 build/app/outputs/flutter-apk/app-release.apk notas.md
#
# O APK não entra na história do main. Ele vai num commit solto, no ramo de
# passagem apk/vN, e o fluxo publicar-apk.yml o guarda na Release e apaga o ramo.
set -euo pipefail
cd "$(dirname "$0")/.."
tag=$1 apk=$2 notas=$3

git ls-remote --exit-code --tags origin "$tag" > /dev/null || { echo "Envie a etiqueta $tag antes: git push origin $tag" >&2; exit 1; }

# Quem assinou a etiqueta assina o envio.
export GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
GIT_AUTHOR_NAME=$(git log -1 --format=%an "$tag") GIT_AUTHOR_EMAIL=$(git log -1 --format=%ae "$tag")
GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL

blob() { git hash-object -w --no-filters "$1"; }
tree() { git mktree; }

fluxo=$(git rev-parse "$tag:.github/workflows/publicar-apk.yml")
fluxos=$(printf '100644 blob %s\tpublicar-apk.yml\n' "$fluxo" | tree)
github=$(printf '040000 tree %s\tworkflows\n' "$fluxos" | tree)
raiz=$(printf '040000 tree %s\t.github\n100644 blob %s\tNOTAS.md\n100644 blob %s\tchumbo-%s.apk\n' "$github" "$(blob "$notas")" "$(blob "$apk")" "$tag" | tree)
envio=$(git commit-tree "$raiz" -m "APK da $tag")

git push origin "$envio:refs/heads/apk/$tag"
echo "Enviado. A Release $tag fica pronta em um ou dois minutos."
