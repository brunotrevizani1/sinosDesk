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

1. Aumente a versão em `Cargo.toml` (`version`) e em `VERSION` nos dois workflows de build
   (`sinosdesk-windows.yml` e `sinosdesk-macos.yml`), igual nos três lugares.
2. Commit e push. Crie e envie a tag: `git tag v1.5.6 && git push origin v1.5.6`.
   Isso roda os builds do Windows e do Mac (~40–60 min cada).
3. Quando os dois ficarem verdes: GitHub → Actions → **sinosDesk release** → Run workflow, com `tag = v1.5.6`.
   Ele baixa os instaladores dessa tag, assina o metadados e cria a Release (não compila nada).
4. Teste a Release (baixe e instale à mão numa máquina). Só depois, na VPS:
   `bash publicar-versao.sh v1.5.6`. A partir daí os clientes abertos recebem o aviso.

> Os clientes só são avisados no passo 4. Os passos 1 a 3 não afetam ninguém.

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
