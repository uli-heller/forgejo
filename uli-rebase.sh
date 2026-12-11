#!/bin/sh
#
# Kopiert von files.md
#
BN="$(basename "$0")"
OLD_TAG="$1"
NEW_TAG="$2"

#set -x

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

git rev-parse "${OLD_TAG}" >/dev/null 2>&1 || {
    echo >&2 "${BN}: Altes Tag '${OLD_TAG}' existiert nicht - ABBRUCH!"
    exit 1
}

git rev-parse "${NEW_TAG}" >/dev/null 2>&1 || {
    echo >&2 "${BN}: Neues Tag '${NEW_TAG}' existiert nicht - ABBRUCH!"
    exit 1
}

git merge-base --is-ancestor "${OLD_TAG}" HEAD || {
    echo >&2 "${BN}: Altes Tag '${OLD_TAG}' ist nicht in HEAD enthalten - ENDE!"
    exit 0
}

git merge-base --is-ancestor "${NEW_TAG}" HEAD && {
    echo >&2 "${BN}: Neues Tag '${NEW_TAG}' ist bereits enthalten in HEAD - ENDE!"
    exit 0
}

LATEST_TAG="$(git describe --tags --abbrev=0)"
LATEST_TAG_COMMIT_ID="$(git rev-parse "${LATEST_TAG}^{commit}")"
LATEST_TAG_PATCH_ID="$(git show "${LATEST_TAG}"|git patch-id --stable|cut -d " " -f 1)"

TMP_BRANCH="rebase-$(date +%Y%m%d%H%M%S)"

git checkout -b "${TMP_BRANCH}"
git rebase --onto "${NEW_TAG}" "${OLD_TAG}"

test -n "$(git status --porcelain)" && {
    echo >&2 "${BN}: Probleme bei 'git rebase' - ABBRUCH!"
    echo >&2 "   (git rebase --onto "${NEW_TAG}" "${OLD_TAG}")"
    (
        set -x
        git rebase --abort
    )
    git checkout "${CURRENT_BRANCH}"
    git branch -D "${TMP_BRANCH}"
    exit 1
}

git show ${NEW_TAG}..HEAD|git patch-id --stable|while read -r patchid commitid; do
    test "${patchid}" = "${LATEST_TAG_PATCH_ID}" && {
        git tag "${LATEST_TAG}-rebased" "${commitid}"
        break
    }
done

git rev-parse "${LATEST_TAG}-rebased" >/dev/null 2>&1 || {
    echo >&2 "${BN}: Tag '${LATEST_TAG}-rebased' nicht gefunden!"
    exit 1
}

git branch --unset-upstream 2>/dev/null
echo "REBASE erfolgreich! ${CURRENT_BRANCH} -> ${TMP_BRANCH}"
exit 0
