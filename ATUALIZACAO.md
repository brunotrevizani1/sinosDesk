# Atualização automática do sinosDesk

O app abre um aviso (modal) quando existe versão nova. Ele pergunta ao servidor a cada
10 minutos enquanto está aberto (inclusive minimizado ou na bandeja) e, se houver versão nova,
traz a janela para frente. O botão **Atualizar agora** baixa, confere a assinatura e instala.

## Como funciona

1. O app faz `POST https://sinosdesk.com.br/version/latest` e recebe `{"url":".../releases/tag/vX.Y.Z"}`.
2. Se `X.Y.Z` for maior que a versão instalada, baixa `sinosdesk-update.json` e `.sig` dessa Release.
3. Só instala se a assinatura bater com a chave pública que está dentro do app
   (`src/update_metadata.rs`) e se o SHA-256 do instalador bater.
4. Os arquivos só são aceitos de `github.com/brunotrevizani1/sinosDesk/releases/download/<tag>/`.

## Configuração única

1. **Segredo no GitHub**: Settings → Secrets and variables → Actions → New repository secret
   - Nome: `SINOSDESK_UPDATE_SIGNING_KEY`
   - Valor: o conteúdo inteiro do arquivo `update-private.pem` (fica no seu PC, fora do repositório).
   - **Guarde uma cópia desse arquivo em local seguro.** Quem tiver essa chave consegue publicar
     atualizações para todos os clientes. Se perder, os apps instalados não aceitam mais nada novo.
2. **Servidor (VPS)**: coloque o bloco de `server-vps/nginx-sinosdesk.conf` no `server { }` do
   domínio, copie `server-vps/publicar-versao.sh` para a VPS e rode uma vez `bash publicar-versao.sh v<versão atual>`.
3. DNS: `sinosdesk.com.br` apontando para a VPS, com certificado HTTPS (Let's Encrypt).

## Lançar uma versão nova

1. Aumente a versão (5 lugares, veja "Quando você mudar algo" abaixo): `Cargo.toml`, `flutter/pubspec.yaml` e `VERSION` nos dois workflows de build
   (`sinosdesk-windows.yml` e `sinosdesk-macos.yml`), igual nos três lugares.
2. Commit e push. Crie e envie a tag: `git tag v1.5.6 && git push origin v1.5.6`.
   Isso roda os builds do Windows e do Mac (~40–60 min cada).
3. Quando os dois ficarem verdes: GitHub → Actions → **sinosDesk release** → Run workflow, com `tag = v1.5.6`.
   Ele baixa os instaladores dessa tag, assina o metadados e cria a Release (não compila nada).
4. Teste a Release (baixe e instale à mão numa máquina). Só depois, na VPS:
   `bash publicar-versao.sh v1.5.6`. A partir daí os clientes abertos recebem o aviso.

> Os clientes só são avisados no passo 4. Os passos 1 a 3 não afetam ninguém.

## Quando você mudar algo (receita para a próxima versão)

Qualquer mudança no app (visual, textos, servidor, correção) só chega aos clientes por uma **versão nova**. Sempre nesta ordem:

1. **Mude o código** e, se for visual, aprove antes uma prévia em HTML.
2. **Suba o número da versão nos 5 lugares, todos iguais** (exemplo 1.5.7):
   - `Cargo.toml` → `version = "1.5.7"` **e** `Cargo.lock` (pacote `rustdesk`, `version = "1.5.7"`; o build do Mac usa `--locked`)
   - `flutter/pubspec.yaml` → `version: 1.5.7+75` (o número depois do `+` sobe 1 a cada versão)
   - `.github/workflows/sinosdesk-windows.yml` → `VERSION: "1.5.7"`
   - `.github/workflows/sinosdesk-macos.yml` → `VERSION: "1.5.7"`
3. **Commit e push.** Se mexeu em `libs/hbb_common`, envie ele primeiro (`cd libs/hbb_common && git push origin update-sinosdesk`), depois o repositório principal e, no principal, o ponteiro do submódulo.
4. **Tag** (inicia os builds de Windows e Mac, ~40–60 min): `git tag v1.5.7 && git push origin v1.5.7`.
5. **Release assinada:** GitHub → Actions → **sinosDesk release** → Run workflow, `tag = v1.5.7` (só depois dos dois builds ficarem verdes).
6. **Teste** a Release: baixe e instale à mão em um PC.
7. **Só então avise os clientes**, na VPS: `bash publicar-versao.sh v1.5.7`. Antes disso ninguém é afetado; depois, todo cliente com o app aberto recebe o modal em até 10 minutos.

Se a mudança for só no servidor (IP, chave, domínio), também precisa de versão nova, porque esses valores ficam dentro do app (`libs/hbb_common/src/config.rs`).

**Para voltar atrás** (versão com problema): na VPS, `bash publicar-versao.sh v<versão boa>` não faz clientes baixarem versão menor (o app só atualiza para versão maior). Corrija e lance uma versão ainda maior.

## Servidor da atualização (VPS)

- Apache com VirtualHost de `sinosdesk.com.br`, HTTPS Let's Encrypt (renova sozinho; e-mail de aviso: o do dono da conta). Arquivo servido: `/var/www/sinosdesk/latest.json`.
- Conferir de qualquer PC: `curl -X POST https://sinosdesk.com.br/version/latest` deve mostrar `{"url":".../releases/tag/vX.Y.Z"}`.
- Reconfigurar do zero numa VPS nova: `bash instalar-vps.sh seu-email` (Ubuntu + Apache).
- Não reinicie Apache/Docker (a VPS roda n8n e evolution-api); use só `systemctl reload apache2`.

## Mac

O app do Mac usa a mesma Release (`.dmg` para Apple Silicon e Intel). Não precisa de conta da Apple:
o updater só confere o hash, a sua assinatura e se o identificador do app é o mesmo do instalado.
O app precisa estar em `/Applications/sinosDesk.app`. **Ainda não foi testado num Mac real.**

## Workflows herdados do RustDesk

`ci`, `flutter-ci`, `flutter-tag`, `fdroid` e `flutter-nightly` estavam ligados a push, tag e agenda.
Foram deixados só com disparo manual, para uma tag nova ou um merge não iniciar builds do RustDesk.

## Limitações atuais

- Versões já instaladas antes desta mudança continuam apontando para o servidor do RustDesk;
  a primeira instalação desta versão precisa ser manual (Windows e Mac).
- Mac: Apple Silicon (ARM) e a troca automática do app ainda precisam de teste num Mac real.

## Dica: erro de compilação não "refaz" a tag

Tags `v*` não podem ser movidas nem apagadas (ruleset). Se o build de uma tag falhar por erro de código, corrija, **suba a versão de novo** e crie uma tag nova. Para só testar se compila, dá para disparar o build sem tag: `git push origin <branch>:build` (o workflow também roda no branch `build`).
