#!/usr/bin/env bash
# Self-contained tests: temporary GPG home and password store.
cd "$(dirname "$0")/.." || exit 1
export PYTHONDONTWRITEBYTECODE=1
ROOT="$PWD"
T="$(mktemp -d)"
trap 'gpgconf --homedir "$T/gpg" --kill all; rm -rf "$T"' EXIT
export GNUPGHOME="$T/gpg" PASSWORD_STORE_DIR="$T/store"
# Nothing from the caller's setup may leak in: a global commit.gpgsign, for
# one, makes every commit fail inside the temporary GPG home.
export HOME="$T" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
for var in "${!PASSWORD_STORE_@}"; do
	[[ $var == PASSWORD_STORE_DIR ]] || unset "$var"
done
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
mkdir -m 700 "$GNUPGHOME"
for who in a b; do
	gpg --quiet --batch --passphrase '' --quick-gen-key "$who@test" future-default default never 2>/dev/null
done

P="$ROOT/pass-secrets"
tty() { python3 "$ROOT/tests/pty_run.py" "$@"; }
dec() { gpg --quiet -d "$PASSWORD_STORE_DIR/$1.gpg"; }
entries() { (cd "$PASSWORD_STORE_DIR/$1" && find . -type f -name '[!.]*.gpg' | sed 's|^\./||; s|\.gpg$||'); }
failed=0
check() {
	local name="$1"; shift
	if "$@" >/dev/null 2>&1; then echo "ok   $name"; else echo "FAIL $name"; failed=1; fi
}
refuses() { ! "$@"; }

"$P" init a@test >/dev/null
# Without commits, the checks on the git log would pass for the wrong reason.
git -C "$PASSWORD_STORE_DIR" rev-parse -q --verify HEAD >/dev/null || { echo "FAIL setup: git cannot commit"; exit 1; }
check "init --obscure" "$P" init --obscure -p HG a@test
check "marker written" grep -qx '# obscure' "$PASSWORD_STORE_DIR/HG/.gpg-id"
check "plain insert" bash -c "echo plainpw | '$P' insert -e Web/site"
check "--obscure refused on used folder" refuses "$P" init --obscure -p Web a@test

tty "Shadow/Instagram" -- "$P" generate HG 20 >/dev/null
entry="HG/$(entries HG)"
check "codename hides the label" refuses grep -q Instagram <<<"$entry"
check "service line stored" test "$(dec "$entry" | sed -n 2p)" = "service: Instagram"
check "password length" test "$(dec "$entry" | head -n1 | tr -d '\n' | wc -c)" -eq 20
history="$(git -C "$PASSWORD_STORE_DIR" log -p --no-textconv --format=%B | strings)"
check "entry was committed" grep -qF "$entry" <<<"$history"
check "label absent from git log" refuses grep -q Instagram <<<"$history"
check "label needs a terminal" refuses "$P" generate HG </dev/null
check "literal new name refused" refuses "$P" generate HG/Netflix
check "literal new name not created" test ! -e "$PASSWORD_STORE_DIR/HG/Netflix.gpg"
check "path traversal refused" refuses tty "../x" -- "$P" generate HG
"$P" init -p HG/Inner b@test >/dev/null
check "nested identity crossing refused" refuses tty "Inner/x" -- "$P" generate HG
check "no inheritance in nested identity" bash -c "echo x | '$P' insert -e HG/Inner/legivel"

printf 'firstpw\nlogin: me\npin: 4321\n' | gpg --quiet --yes -e -r a@test -o "$PASSWORD_STORE_DIR/$entry.gpg"
"$P" generate -i "$entry" 12 >/dev/null
check "generate -i keeps fields" grep -q 'login: me' <<<"$(dec "$entry")"
tty "Banks/Acme" $'pw\nuser: x\n\x04' -- "$P" insert -m HG >/dev/null
multi="HG/Banks/$(entries HG/Banks)"
check "multiline insert adds label" test "$(dec "$multi")" = "$(printf 'pw\nservice: Acme\nuser: x')"
tty "Mail" "s3cret" "s3cret" -- "$P" insert HG >/dev/null
mail="HG/$(cd "$PASSWORD_STORE_DIR/HG" && find . -maxdepth 1 -name '[!.]*.gpg' | sed 's|^\./||; s|\.gpg$||')"
printf 'old\nservice: Mail\nlogin: me@x\n' | gpg --quiet --yes -e -r a@test -o "$PASSWORD_STORE_DIR/$mail.gpg"
tty "y" "novo" "novo" -- "$P" insert "$mail" >/dev/null
check "insert over entry keeps fields" test "$(dec "$mail")" = "$(printf 'novo\nservice: Mail\nlogin: me@x')"
EDITOR="sed -i /^service/d" "$P" edit "$mail" >/dev/null 2>&1
check "edit restores removed service line" grep -qx 'service: Mail' <<<"$(dec "$mail")"
check "edit unchanged new entry aborts" refuses tty "Vazio" -- env EDITOR=true "$P" edit HG

logical="$("$P" ls --logical)"
check "ls --logical shows label" grep -q "$mail.*Mail" <<<"$logical"
check "ls hides label" refuses grep -q Mail <<<"$("$P" ls)"

check "grep finds field" grep -q "$mail" <<<"$(tty "me@x" -- "$P" grep HG .)"
check "grep never matches password" refuses grep -q "$mail" <<<"$(tty "novo" -- "$P" grep HG .)"
check "grep never matches pin" refuses grep -q "$entry" <<<"$(tty "4321" -- "$P" grep HG Shadow)"
check "grep --key" grep -q 'login: me@x' <<<"$(tty "me" -- "$P" grep HG . --key login)"
check "pass grep skips obscured" refuses grep -q "$mail" <<<"$("$P" grep me@x 2>/dev/null)"

check "mv into obscured needs folder" refuses "$P" mv Web/site HG/nome
"$P" mv Web/site HG/Sites/ >/dev/null 2>&1
moved="HG/Sites/$(entries HG/Sites)"
check "mv into obscured renames" test ! -e "$PASSWORD_STORE_DIR/Web/site.gpg"
check "mv into obscured labels" test "$(dec "$moved" | sed -n 2p)" = "service: site"
message="$(git -C "$PASSWORD_STORE_DIR" log -1 --format=%B)"
check "move was committed" grep -qF "$moved" <<<"$message"
check "move commit has no old name" refuses grep -qw site <<<"$message"
"$P" mv "$moved" HG/ >/dev/null 2>&1
check "mv between folders keeps codename" test -f "$PASSWORD_STORE_DIR/HG/${moved##*/}.gpg"
"$P" cp "HG/${moved##*/}" Web/restaurado >/dev/null 2>&1
check "cp out of obscured" grep -q 'service: site' <<<"$(dec Web/restaurado)"
check "folder of plain names refused" refuses "$P" mv Web HG/Web
check "deinit of used identity refused" refuses "$P" init -p HG ""
"$P" init -p HG a@test b@test >/dev/null 2>&1
check "re-init keeps marker" grep -qx '# obscure' "$PASSWORD_STORE_DIR/HG/.gpg-id"
check "working tree clean" test -z "$(git -C "$PASSWORD_STORE_DIR" status --porcelain)"

# git is mandatory
printf '#!/bin/sh\nexit 1\n' > "$T/fail"; chmod +x "$T/fail"
check "failed commit is an error" refuses env GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=commit.gpgsign GIT_CONFIG_VALUE_0=true GIT_CONFIG_KEY_1=gpg.program GIT_CONFIG_VALUE_1="$T/fail" "$P" generate Web/falha
mv "$PASSWORD_STORE_DIR/.git" "$T/git.bak"
check "write refused without git" refuses "$P" generate Web/semgit
check "nothing written without git" test ! -e "$PASSWORD_STORE_DIR/Web/semgit.gpg"

exit $failed
