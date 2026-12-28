# pass-secrets

[Português](README.md)

[password-store](https://www.passwordstore.org/) 1.7.4 with obscured
identities, a reduced version of Endpass. Same store, same `PASSWORD_STORE_*`
variables, same commands as `pass`.

## Install

```bash
install -Dm755 pass-secrets ~/.local/bin/pass-secrets
```

Needs what `pass` needs: bash, gpg, git, tree and getopt.

## Git is mandatory

`init` creates the repository if there is none. Without one, no command writes,
and a failed commit is an error.

## Obscured identities

```bash
pass-secrets init --obscure -p HG YOUR_FINGERPRINT   # empty folder only
pass-secrets generate HG
# Path inside HG (e.g. Shadow/Instagram): Shadow/Instagram
#   -> writes HG/Shadow/Bavod.gpg with the line "service: Instagram"
```

| Command | Behaviour |
| :--- | :--- |
| `insert ID`, `edit ID`, `generate ID [length]` | New entry: the real path is typed in the terminal, never passed as an argument. |
| `insert`, `edit`, `generate` on a codename | Changes the entry and keeps its name. |
| `ls` | Physical names. |
| `ls --logical [folder]` | Decrypts and shows codename and name. |
| `grep ID SCOPE [--key name]` | Pattern typed in the terminal. Scope: `.` (loose entries), folder or entry. |
| `mv`/`cp` into an obscured identity | The destination of an entry is a folder; the codename is automatic. |

Only file names are obscured: folder names stay readable. No inheritance: a
nested identity is obscured only if it has its own marker.

## Limits

- Git history keeps the old names of moved entries.
- `ls --logical` and `grep` decrypt one entry at a time.
- Number, dates and sizes of files remain visible.
- Plain `pass` reads and writes the store but does not obscure, and `pass init`
  on an obscured identity removes the `# obscure` marker.
- The marker is protected from tampering only with `PASSWORD_STORE_SIGNING_KEY`.

## Tests

```bash
tests/run.sh   # also needs python3
```

## License

GPLv2+, like password-store by Jason A. Donenfeld.
