# Implementações possíveis

O objetivo atual do pass-secrets é fazer a ponte com o formato de
obscurecimento do Endpass, mantendo o comportamento do pass. Os itens abaixo
são decisões do Endpass que **não** estão planejadas aqui. Só entram se o
objetivo do projeto mudar.

- `edit` altera apenas entradas existentes.
- Comando `change` para trocar a senha: interativo, copia a senha nova e grava
  só após confirmação.
- `cp` não copia o campo `backup`.
- Sintaxe `mv`/`cp ID ORIGEM DESTINO [--to ID]`.
- `edit` falha sem `/dev/shm`, em vez de avisar.
- Fim do atalho `pass-secrets NOME`: a senha só é mostrada com `show`.
