# sinosDesk

Cliente de acesso remoto baseado no [RustDesk](https://github.com/rustdesk/rustdesk) (AGPL-3.0).
Este fork só muda nome, logo e servidor padrão; o código-fonte continua aberto aqui, como a licença exige.

## O que já foi feito

- Nome do app: `sinosDesk` (em `libs/hbb_common/src/config.rs` → `APP_NAME`, no fork
  [sinosDesk-hbb_common](https://github.com/brunotrevizani1/sinosDesk-hbb_common)).
  Os textos da interface que dizem "RustDesk" são trocados automaticamente pelo nome do app.
- Metadados do `.exe` do Windows (`Cargo.toml`, `flutter/windows/runner/Runner.rc`, `main.cpp`).
- Workflow `.github/workflows/sinosdesk-windows.yml` que gera o `.exe` do Windows.
- Arquivos do servidor em `server-oracle/`.

## 1. Servidor na Oracle Cloud (gratuito)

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

- [ ] Servidor próprio (Oracle sem capacidade gratuita até aqui). O app usa o servidor público do RustDesk.
- [ ] Indicar o link do código-fonte na página de download (AGPL).
- [ ] Decidir sobre assinatura digital e atualização automática.
