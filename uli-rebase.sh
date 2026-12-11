#!/bin/sh
#
# Kopiert von files.md
#
BN="$(basename "$0")"
OLD_TAG="$1"
NEW_TAG="$2"

# erstmal prüfen, ob der checkout ok ist
test -n "$(git status --porcelain)" && {
    echo >&2 "${BN}: Kein sauberer 'git status' -> bitte 'git commit ...' ausführen - ABBRUCH!"
    exit 1
}
CURRENT_BRANCH="$(git branch --show-current)"
test -z "${CURRENT_BRANCH}" && {
    echo >&2 "${BN}: Kein aktiver Git-Branch -> ABBRUCH!"
    exit 1
}

git fetch upstream --quiet
git fetch upstream --quiet --tags

# prüfen, ob upstream/main divergiert ist
git merge-base --is-ancestor upstream/main HEAD && {
    echo >&2 "${BN}: upstream/main ist bereits in 'main' enthalten - ENDE!"
    exit 0
}

TAG="$(git describe --tags --abbrev=0)"
TAG_COMMIT_ID="$(git rev-parse "${TAG}^{commit}")"
TAG_PATCH_ID="$(git show "${TAG}"|git patch-id --stable|cut -d " " -f 1)"

git rebase upstream/main

test -n "$(git status --porcelain)" && {
    echo >&2 "${BN}: Probleme bei 'git rebase' - ABBRUCH!"
    git rebase --abort
    exit 1
}

git show upstream/main..HEAD|git patch-id --stable|while read -r patchid commitid; do
    test "${patchid}" = "${TAG_PATCH_ID}" && {
	git tag "${TAG}-rebased" "${commitid}"
	break
    }
done

git rev-parse "${TAG}-rebased" >/dev/null 2>&1 || {
    echo >&2 "${BN}: Tag '${TAG}-rebased' nicht gefunden!"
    exit 1
}
exit 0
