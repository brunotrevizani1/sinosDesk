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

1. Aumente a versão em `Cargo.toml` (`version`) e em `.github/workflows/sinosdesk-windows.yml` (`VERSION`), igual nos dois.
2. Commit e push. Crie e envie a tag: `git tag v1.5.6 && git push origin v1.5.6`.
3. O workflow compila (~40–60 min), assina e cria a Release com o instalador.
4. Quando a Release aparecer, na VPS: `bash publicar-versao.sh v1.5.6`. A partir daí os clientes são avisados.

> Os clientes só recebem o aviso quando o item 4 é feito. Dá para testar a Release antes disso.

## Limitações atuais

- Só Windows. Para o Mac falta o workflow gerar o `.dmg` assinado no mesmo formato.
- Versões antigas (instaladas antes desta mudança) continuam apontando para o servidor do RustDesk;
  a primeira instalação desta versão precisa ser manual.
