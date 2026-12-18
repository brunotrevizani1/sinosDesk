# sinosDesk

Cliente de acesso remoto baseado no [RustDesk](https://github.com/rustdesk/rustdesk) (AGPL-3.0).
Este fork só muda nome, logo e servidor padrão; o código-fonte continua aberto aqui, como a licença exige.

## O que já foi feito

- Nome do app: `sinosDesk` (em `libs/hbb_common/src/config.rs` → `APP_NAME`, no fork
  [sinosDesk-hbb_common](https://github.com/brunotrevizani1/sinosDesk-hbb_common)).
  Os textos da interface que dizem "RustDesk" são trocados automaticamente pelo nome do app.
- Metadados do `.exe` do Windows (`Cargo.toml`, `flutter/windows/runner/Runner.rc`, `main.cpp`).
- Workflow `.github/workflows/sinosdesk-windows.yml` que gera o `.exe` do Windows.
- Arquivos do servidor em `server-oracle/` (script usado como referência; hoje o servidor roda na VPS, veja abaixo).

## Servidor em uso: VPS da empresa

- O app aponta para a VPS **31.97.164.192** (`RENDEZVOUS_SERVERS` e `RS_PUB_KEY` em `libs/hbb_common/src/config.rs`, commit `ab30770` do fork `sinosDesk-hbb_common`). Não usa mais os servidores públicos do RustDesk.
- Na VPS roda `~/rustdesk/compose.yml` com os containers `hbbs` (`hbbs -r 31.97.164.192:21117`) e `hbbr`, em `network_mode: host`, dados em `./data`.
- Firewall (ufw): TCP 21115-21119 e UDP 21116 liberados. Se houver firewall no painel da Hostinger, as mesmas portas precisam estar abertas lá.
- A chave pública está em `~/rustdesk/data/id_ed25519.pub`. Nunca compartilhe a `id_ed25519` (sem `.pub`) nem a senha da VPS.
- A VPS também roda n8n e evolution-api: não reiniciar sem combinar (o aviso "System restart required" fica de lado por isso).
- Para ver as conexões: `docker logs hbbs --tail 20`.
- Máquinas que já usaram o app podem ter um servidor salvo em Configurações → Rede, que sobrepõe o padrão.

## Atualização automática (servidor pronto em 18/12/2026; falta testar o modal com duas versões)

Detalhes e passo a passo em **[ATUALIZACAO.md](ATUALIZACAO.md)**. Resumo:

- O app pergunta a versão nova a `https://sinosdesk.com.br/version/latest` (a cada 10 min enquanto aberto) e mostra um modal "Atualização disponível" com o botão **Atualizar agora**, trazendo a janela para frente.
- Os instaladores ficam nas Releases do GitHub deste repositório. O app só instala se o arquivo bater com o hash e com a **assinatura da nossa chave** (chave pública embutida em `src/update_metadata.rs`). Não é assinatura do Windows/Apple, é uma assinatura própria das atualizações.
- Windows e Mac usam a mesma Release (`sinosdesk-release.yml`, disparado à mão depois dos builds da tag). **Decisão antiga revista:** o Mac pode atualizar sozinho sem conta da Apple (o updater só compara o identificador do app), mas **nunca foi testado num Mac real**.
- Sem assinatura digital do `.exe` (decisão: não pagar certificado); o SmartScreen avisa na primeira vez.
- **Chave privada:** `C:\Users\sinos\sinosdesk-keys\update-private.pem` (fora do repositório). Já foi colocada como segredo `SINOSDESK_UPDATE_SIGNING_KEY` no GitHub. **Guardar uma cópia em local seguro.** Sem ela, nenhum app instalado aceita atualização nova; com ela, qualquer um publica atualização para todos os clientes.

## 1. Servidor na Oracle Cloud (gratuito, não usado)

1. Crie conta em https://cloud.oracle.com (pede cartão só para verificação; Always Free não cobra).
2. **Compute → Instances → Create instance**
   - Image: **Ubuntu 22.04 ou 24.04**
   - Shape: **VM.Standard.A1.Flex** (ARM, 1 OCPU / 6 GB já sobra) ou **VM.Standard.E2.1.Micro**
   - Baixe a chave SSH que ela gerar.
3. **Liberar portas na Oracle** (além do firewall da VM):
   Instance → Subnet → Security List → *Add Ingress Rules*:
   - Source `0.0.0.0/0`, TCP, portas `21114-21119`
   - Source `0.0.0.0/0`, UDP, porta `21116`
4. Entre na VM e rode o instalador:
   ```bash
   ssh -i chave.key ubuntu@IP_DA_VM
   git clone https://github.com/brunotrevizani1/sinosDesk.git --depth 1 --no-recurse-submodules
   bash sinosDesk/server-oracle/instalar.sh
   ```
   No final ele mostra o **IP** e a **Chave**.

> Dica: em *Networking → Reserved Public IPs* reserve o IP, para ele não mudar.

## 2. Colocar o servidor dentro do app

No fork `sinosDesk-hbb_common`, arquivo `src/config.rs`:

```rust
pub const RENDEZVOUS_SERVERS: &[&str] = &["IP_DA_ORACLE"];
pub const RS_PUB_KEY: &str = "CHAVE_DO_SERVIDOR";
```

Depois atualize o submódulo aqui (`git submodule update --remote libs/hbb_common`, commit e push)
e rode o build de novo.

## 3. Logo

Troque estes arquivos (mantendo nome e tamanho):

- `res/icon.ico`, `res/tray-icon.ico`, `res/icon.png`, `res/32x32.png`, `res/64x64.png`, `res/128x128.png`, `res/128x128@2x.png`
- `flutter/windows/runner/resources/app_icon.ico`
- `flutter/assets/icon.svg`

## 4. Gerar o .exe

GitHub → aba **Actions** → **sinosDesk Windows build** → **Run workflow**.
Leva ~40–60 min. No final, em *Artifacts*, baixe `sinosDesk-windows-x86_64` (só o `-install.exe`).

O `.exe` não é assinado digitalmente, então o Windows SmartScreen/antivírus pode avisar na primeira vez.

## Visual

- Tela inicial: `flutter/lib/desktop/widgets/sinos_home.dart`.
- Acesso por clique é o padrão (`approve-mode` em `src/common.rs`). Para acesso sem ninguém no PC, configure senha em Configurações → Segurança.
- O build também roda com push no branch `build`: `git push origin master:build`.

## Build do Mac

- Actions → **sinosDesk macOS build** (também roda no push do branch `build`). Gera `sinosDesk-macos-apple-silicon` (M1 ou mais novo) e `sinosDesk-macos-intel`.
- O app não tem assinatura da Apple: na primeira abertura, Ajustes → Privacidade e Segurança → **Abrir Mesmo Assim**.
- Arraste para **Aplicativos** e libere Gravação de Tela, Acessibilidade e Monitoramento de Entrada.

## Recursos desligados

Em `load_custom_client` (`src/common.rs`): impressora remota e conta/login.

## Comportamentos próprios do sinosDesk

- Impressora remota e conta/login desligados.
- Bloquear a entrada do usuário é sempre permitido (sem opção nas configurações).
- Windows controlado: o mouse local tem prioridade; o remoto espera 2 s (`src/platform/local_mouse.rs`).
- Sessão remota abre em escala adaptada; a tela inicial cresce junto com a janela.
- Tela **Sobre**: aviso "baseado no RustDesk (AGPL-3.0)" e link do código-fonte.
- **Histórico de atendimentos** (1.5.9, `flutter/lib/desktop/widgets/sinos_history.dart`): botão de relógio na barra "Acessar outro computador" abre um modal centralizado com os últimos computadores acessados (5 recentes; "Ver todos" mostra a lista com busca por nome/ID e grupos Hoje/Ontem/Esta semana/Mais antigos). Guardado só neste PC (opção local `sinos-history`, no máximo 200, um item por computador com o horário do último acesso). O nome vem do alias/nome do computador que o app já conhece; sem ele aparece só o ID. Não registra duração. Registro acontece ao clicar em Conectar (ou em "Conectar de novo").

## Pendências (anotado em 14/12/2026)

### Testar de novo os builds

Conferir em [Actions](https://github.com/brunotrevizani1/sinosDesk/actions) se o último envio para `build` ficou verde.

- [ ] Windows: instalar o `-install.exe` novo; a barra de baixo deve mostrar **Pronto** (se não, **Iniciar serviço**).
- [ ] Conexão nos dois sentidos, Windows ↔ Windows (já funcionou antes das últimas mudanças).
- [ ] Mouse: com o usuário mexendo o mouse dele, o remoto trava e volta 2 s depois.
- [ ] **Bloquear entrada do usuário** e desbloquear (cliente Windows com o app instalado).
- [ ] Tela remota encaixada na janela e tela inicial maximizada.
- [ ] Mac → Windows e Windows → Mac. O app do Mac ainda não foi testado.
- [ ] Mac Apple Silicon (ARM): compila desde 15/12/2026 (run #7 do branch `build`), mas **ainda não foi testado num Mac M1/M2/M3**.
  O GitHub não entrega máquina ARM (`not acquired by Runner`), então o ARM é compilado de forma cruzada na máquina Intel (`macos-26-intel`, alvo `aarch64-apple-darwin`, dependências `arm64-osx`).
  Se uma tentativa falhar por "runner lost communication", use **Re-run failed jobs**; o artefato de cada job fica na tentativa em que ele passou (menu "Latest #N" no run).

### Antes de distribuir aos clientes

- [x] Servidor próprio: feito na VPS (31.97.164.192). Falta testar a conexão com o build novo (dois PCs; `docker logs hbbs`).
- [x] Link do código-fonte: está na aba **Sobre** do app (AGPL).
- [x] Assinatura digital: decidido não assinar. Mac sem atualização automática: decidido.
- [ ] Atualização automática no Windows: fazer quando o domínio for liberado (veja "Atualização sem reinstalar").

## Estado em 17–18/12/2026

Pasta local: `C:\Users\sinos\sinosDesk`, branch `update-sinosdesk` (e o submódulo `libs/hbb_common`, mesmo nome de branch).
Para enviar: primeiro `libs/hbb_common` (`git push origin update-sinosdesk`), depois o repositório principal.
Nada compilou ainda: o primeiro build de teste do Windows é onde um erro de sintaxe pode aparecer.

### Commits locais (ainda não enviados)

1. `sinosDesk: signed auto-update with mandatory modal` — updater apontado para este repositório, chave própria, modal (`flutter/lib/desktop/widgets/sinos_update_modal.dart`), URL de versão em `hbb_common` (`https://sinosdesk.com.br/version/latest`), `server-vps/` (Nginx + `publicar-versao.sh`).
2. `sinosDesk: remove links to rustdesk.com from the desktop UI` — saíram o "powered by", preços, ajuda do Linux, privacidade/site na tela Sobre e o link do contrato na instalação. Ficou só o link **Código-fonte** (exigência da AGPL). O celular (`flutter/lib/mobile`) e mensagens internas em Rust ainda têm links; não foram mexidos.
3. `sinosDesk: unified signed release ...` — workflow `sinosdesk-release.yml`; builds também em tag `v*`; `ci`, `flutter-ci`, `flutter-tag`, `fdroid` e `flutter-nightly` ficaram só com disparo manual (antes disparavam em push, tag e todas as noites).

### Falta fazer, em ordem

- [ ] **DNS:** o chefe (dono do domínio no Registro.br) precisa criar um registro `A` de `sinosdesk.com.br` para `31.97.164.192`. Alternativa sem domínio: trocar o app para ler um `version.json` do próprio GitHub (GET em vez de POST).
- [ ] **VPS:** instalar Nginx + certbot, colocar o bloco de `server-vps/nginx-sinosdesk.conf`, levar `publicar-versao.sh` (passo a passo na conversa; resumo em `ATUALIZACAO.md`). Ela também roda n8n e evolution-api: não reiniciar sem combinar.
- [ ] Enviar os branches ao GitHub e rodar um build de teste do Windows (`git push origin master:build` ou o branch novo).
- [ ] Testar o modal: precisa do DNS + VPS prontos e de duas versões (instalar a nova à mão uma vez, depois lançar outra e ver o aviso).
- [ ] Testar a Release assinada (tag `v1.5.6` + workflow **sinosDesk release**).
- [ ] Teste num Mac real (Apple Silicon e Intel), incluindo a atualização automática.
- [ ] Política de privacidade própria (o app não tem mais a do RustDesk): criar página e colocar o link na tela Sobre.
- [ ] Versões já instaladas (1.5.5, Windows e Mac) apontam para o RustDesk: a primeira instalação desta versão é manual.

### Segurança do repositório (feito pelo navegador)

- Segredo `SINOSDESK_UPDATE_SIGNING_KEY` criado em Settings → Secrets → Actions.
- Ruleset de branch criado para a `master` (conferir se está **Active**). Ruleset de tags `v*` (Restrict updates + deletions, sem restringir criação) em andamento: conferir em Settings → Rulesets.
- Settings → Actions → General: "Require approval for all external contributors" e permissões do workflow só de leitura (conferir se foram salvos).
- Ativar a verificação em duas etapas na conta do GitHub, se ainda não estiver.
- Só o dono deve ser colaborador: quem tem escrita consegue ler o segredo por um workflow.

### Decisões e conversas desta sessão

- **Chamada de voz:** já existe no app (menu de chat na barra da sessão) e foi testada: funcionou. Exige "Ativar áudio" em Configurações → Segurança no PC controlado e microfone no Windows.
- **Gravação de tela:** grava só vídeo (`libs/scrap/src/common/record.rs`), **sem áudio**. Dar áudio a ela é trabalho médio-difícil; decidido não fazer. Pasta padrão: `Vídeos\sinosDesk` do técnico; no cliente instalado como serviço, `C:\ProgramData\sinosDesk\recording`. Para gravar treinamento: o treinador grava pelo Mac (`Cmd+Shift+5` com microfone, ou OBS se precisar também da voz do cliente).
- **Abrir conexões em abas:** deixar como está (opção "Open connection in new tab" em Configurações → Geral).
- **Licença:** pode tirar links e marca do RustDesk, mas é obrigatório manter os avisos de copyright/licença, o código-fonte aberto e a indicação "baseado no RustDesk (AGPL-3.0)". Isto não é consultoria jurídica.
- **Servidor em uso:** VPS da empresa (31.97.164.192), não mais o público do RustDesk (já estava; o texto antigo deste arquivo dizia o contrário).

### Estado em 18/12/2026 (atualização automática no ar)

- **DNS:** `sinosdesk.com.br` (Registro.br) → A `31.97.164.192`. Feito pelo dono do domínio.
- **VPS (Ubuntu 24.04):** o servidor web é o **Apache** (não Nginx). Existe um VirtualHost só do domínio (`/etc/apache2/sites-available/sinosdesk.com.br.conf` + o `-le-ssl.conf` do certbot). `/version/latest` devolve o arquivo estático `/var/www/sinosdesk/latest.json` (Apache aceita POST em arquivo estático). HTTPS Let's Encrypt, renovação automática (vence 18/03/2027). Firewall `ufw` com 80 e 443 liberadas. A VPS também roda n8n e evolution-api: **não reiniciar Apache/Docker sem combinar** (só `reload`).
- Um Nginx foi instalado por engano e ficou **desligado** (a porta 80 é do Apache); pode remover: `apt-get remove -y nginx nginx-common python3-certbot-nginx`.
- `latest.json` aponta para a v1.5.5 (marcador). Só passa a avisar os clientes quando rodar `publicar-versao.sh vX.Y.Z` na VPS.
- **Modal novo** (`flutter/lib/desktop/widgets/sinos_update_modal.dart`): topo azul com ícone e versão, cartão laranja "sem atualizar, a conexão pode falhar / incompatível", botão grande **Atualizar agora**. Sem botão de fechar.
- Versão subiu para **1.5.8** (v1.5.6 e v1.5.7 falharam no build do Windows por erros de compilação do modal; tags `v*` não podem ser movidas, então cada correção exigiu versão nova) (`Cargo.toml`, `flutter/pubspec.yaml` `1.5.8+76`, `VERSION` nos dois workflows). A 1.5.8 é a primeira que traz o modal; as 1.5.5 instaladas apontam para o RustDesk e **precisam de instalação manual uma vez**.
- Scripts da VPS em `server-vps/`: `instalar-vps.sh` (Apache + HTTPS, rodado uma vez) e `publicar-versao.sh` (avisa os clientes).
- **Como lançar a próxima versão:** ver "Quando você mudar algo" em [ATUALIZACAO.md](ATUALIZACAO.md).
