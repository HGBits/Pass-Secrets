# pass-secrets

[English](README-EN.md)

O [password-store](https://www.passwordstore.org/) 1.7.4 com identidades
obscurecidas, uma versão reduzida do Endpass. Usa a mesma store, as mesmas
variáveis `PASSWORD_STORE_*` e os mesmos comandos do `pass`.

## Instalação

```bash
install -Dm755 pass-secrets ~/.local/bin/pass-secrets
```

Depende do que o `pass` já usa: bash, gpg, git, tree e getopt.

## Git obrigatório

O `init` cria o repositório se ele não existir. Sem repositório, nenhum comando
grava, e uma falha de commit é um erro.

## Identidades obscurecidas

```bash
pass-secrets init --obscure -p HG SEU_FINGERPRINT   # só em pasta vazia
pass-secrets generate HG
# Path inside HG (e.g. Shadow/Instagram): Shadow/Instagram
#   -> grava HG/Shadow/Bavod.gpg com a linha "service: Instagram"
```

| Comando | Comportamento |
| :--- | :--- |
| `insert ID`, `edit ID`, `generate ID [tamanho]` | Entrada nova: o caminho real é pedido no terminal, nunca por argumento. |
| `insert`, `edit`, `generate` com o codinome | Altera a entrada; o nome é preservado. |
| `ls` | Mostra os nomes físicos. |
| `ls --logical [pasta]` | Decifra e mostra codinome e nome. |
| `grep ID ESCOPO [--key chave]` | Pede o padrão no terminal. Escopo: `.` (entradas soltas), pasta ou entrada. |
| `mv`/`cp` para uma identidade obscurecida | O destino de uma entrada é uma pasta; o codinome é automático. |

Só o nome do arquivo é obscurecido: nomes de pastas ficam legíveis. Não há
herança: uma identidade aninhada só é obscurecida se tiver a própria marca.

## Limites

- O histórico do git guarda os nomes antigos de entradas movidas.
- `ls --logical` e `grep` decifram uma entrada por vez.
- Quantidade, datas e tamanho dos arquivos continuam visíveis.
- O `pass` puro lê e grava a store, mas não obscurece, e um `pass init` numa
  identidade obscurecida apaga a marca `# obscure`.
- A marca só é protegida contra adulteração se `PASSWORD_STORE_SIGNING_KEY`
  estiver definida.

## Testes

```bash
tests/run.sh   # precisa também de python3
```

## Licença

GPLv2+, como o password-store, de Jason A. Donenfeld.
