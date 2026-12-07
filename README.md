<h1 align="center">Holyrics no Termux</h1>

<p align="center">
  Rode o <a href="https://holyrics.com.br/">Holyrics</a> no Android, dentro do Termux,<br>
  mesmo sendo um programa de computador feito para outra arquitetura.
</p>

<p align="center">
  <img alt="Plataforma" src="https://img.shields.io/badge/plataforma-Android%20ARM64-3DDC84?logo=android&logoColor=white">
  <img alt="Termux" src="https://img.shields.io/badge/Termux-proot--distro-000000?logo=gnometerminal&logoColor=white">
  <img alt="Java" src="https://img.shields.io/badge/Java-8%20%2B%20JavaFX-ED8B00?logo=openjdk&logoColor=white">
</p>

> [!IMPORTANT]
> **Projeto não oficial.** O Holyrics pertence à Lima Giran Ltda. Este repositório **não distribui o programa**: os scripts baixam o instalador do site oficial. Não existe suporte do fabricante para este método.

## Sumário

- [Visão geral](#visão-geral)
- [Como funciona](#como-funciona)
- [Requisitos](#requisitos)
- [Instalação rápida](#instalação-rápida)
- [Uso](#uso)
- [Instalação manual, etapa por etapa](#instalação-manual-etapa-por-etapa)
- [Scripts completos](#scripts-completos)
- [Solução de problemas](#solução-de-problemas)
- [Limitações conhecidas](#limitações-conhecidas)
- [Testado em](#testado-em)
- [Estrutura do repositório](#estrutura-do-repositório)
- [Contribuindo](#contribuindo)
- [Licença e avisos](#licença-e-avisos)

---

## Visão geral

O Holyrics é um programa de projeção de letras e versículos feito em **Java 8 com JavaFX**, distribuído para Windows, Linux (x86_64) e Mac. Rodá-lo no celular esbarra em três obstáculos:

1. O celular tem processador **ARM64**, e o instalador Linux é para **x86_64**.
2. O Termux não tem interface gráfica nem Java 8 com JavaFX.
3. O instalador é um **AppImage**, que depende de FUSE, indisponível no ambiente do Termux.

Os scripts deste repositório contornam esses três pontos e deixam tudo pronto com um único comando.

## Como funciona

```text
Android
└── Termux
    ├── Termux:X11 ............... tela gráfica
    └── proot-distro: Ubuntu (ARM64)
        ├── XFCE ................. ambiente de janelas leve
        ├── qemu-user + libs amd64 ... usado só para extrair o instalador x86
        ├── JDK 8 ARM64 com JavaFX ... BellSoft Liberica Full (ou Azul Zulu FX)
        └── Holyrics.jar ......... executado com o JDK ARM64
```

| Problema | Solução adotada |
|---|---|
| O instalador `.run` é x86_64 e não executa no ARM (`required file not found`) | `qemu-user` e bibliotecas `amd64` (multiarquitetura), usados uma única vez |
| O AppImage exige FUSE (`libfuse.so.2`) | Extração com `--appimage-extract`, sem FUSE |
| O JRE embutido no instalador é x86 | É ignorado: o `Holyrics.jar` roda com um JDK ARM64 |
| `NoClassDefFoundError: javafx/application/Platform` | O OpenJDK 8 do Ubuntu não inclui JavaFX; usa-se um JDK 8 **Full** |
| Não há GPU disponível no proot | `-Dprism.order=sw` (JavaFX renderizando por software) |

## Requisitos

- Android em aparelho **ARM64 (aarch64)**
- **Termux** instalado pelo [F-Droid](https://f-droid.org/packages/com.termux/) ou pelo [GitHub](https://github.com/termux/termux-app/releases) (a versão da Play Store está desatualizada)
- App **[Termux:X11](https://github.com/termux/termux-x11/releases)** instalado (APK)
- Cerca de **3 GB livres** (Ubuntu, XFCE, JDK e Holyrics; só o instalador do Holyrics tem ~250 MB)
- Conexão com a internet durante a instalação

## Instalação rápida

**1.** Instale o Termux e o Termux:X11 (links em [Requisitos](#requisitos)).

**2.** No Termux, clone o repositório e execute o instalador:

```bash
pkg install -y git
git clone https://github.com/SEU_USUARIO/holyrics-termux.git
cd holyrics-termux
bash install-termux.sh
```

> [!NOTE]
> Troque `SEU_USUARIO` pelo seu usuário do GitHub. O processo leva um bom tempo, dependendo da conexão, porque baixa o Ubuntu, o XFCE, o JDK e o instalador do Holyrics.

Sem copiar o repositório, também funciona colocar os três arquivos `.sh` numa mesma pasta (veja [Scripts completos](#scripts-completos)) e rodar `bash install-termux.sh`.

**Sem o VLC** (economiza espaço):

```bash
INSTALL_VLC=0 bash install-termux.sh
```

**Usando um instalador já baixado:** rode `termux-setup-storage`, coloque o arquivo `Holyrics-linux-setup-*.run` na pasta **Downloads** do Android e execute o instalador normalmente. O script procura o arquivo em `~/holyrics` e em `/mnt/downloads` (a pasta Downloads vista de dentro do Ubuntu).

## Uso

```bash
bash ~/start-holyrics.sh
```

O script inicia o Termux:X11, o PulseAudio, o XFCE e o Holyrics. Se o app Termux:X11 não abrir sozinho, abra-o manualmente.

Para abrir apenas o Holyrics, com o desktop já rodando, entre no Ubuntu e execute o atalho:

```bash
proot-distro login ubuntu --shared-tmp
~/holyrics.sh
```

## Instalação manual, etapa por etapa

Útil para entender o que os scripts fazem ou para instalar à mão. Preste atenção ao prompt de cada etapa: `~ $` é o **Termux**; `root@localhost:~#` é o **Ubuntu**.

### Etapa 1: Termux

```bash
pkg update -y && pkg install -y x11-repo
pkg install -y termux-x11-nightly proot-distro pulseaudio wget procps
proot-distro install ubuntu
proot-distro login ubuntu --shared-tmp
```

### Etapa 2: dependências no Ubuntu

```bash
apt update
apt install -y wget ca-certificates file unzip procps gnupg xfce4 dbus-x11 \
  fonts-dejavu libgl1 libxtst6 libxxf86vm1 qemu-user \
  libgtk-3-0t64 libasound2t64 vlc
```

> [!TIP]
> Em versões do Ubuntu anteriores à transição `t64`, use `libgtk-3-0` e `libasound2` no lugar dos nomes com `t64`.

### Etapa 3: arquitetura amd64 (só para extrair o instalador)

```bash
dpkg --add-architecture amd64
CODENAME=$(. /etc/os-release; echo "$VERSION_CODENAME")

# restringe as fontes atuais a arm64
sed -i '/^Types:/a Architectures: arm64' /etc/apt/sources.list.d/ubuntu.sources

cat > /etc/apt/sources.list.d/amd64.list <<EOF
deb [arch=amd64] http://archive.ubuntu.com/ubuntu $CODENAME main universe
deb [arch=amd64] http://archive.ubuntu.com/ubuntu $CODENAME-updates main universe
deb [arch=amd64] http://security.ubuntu.com/ubuntu $CODENAME-security main universe
EOF

apt update
apt install -y libc6:amd64 libstdc++6:amd64 zlib1g:amd64
```

### Etapa 4: baixar e extrair o Holyrics

```bash
mkdir -p ~/holyrics && cd ~/holyrics
wget -O Holyrics-linux-setup.run "https://holyrics.com.br/download/app/download-setup-linux.php"
chmod +x Holyrics-linux-setup.run
qemu-x86_64 -L / ./Holyrics-linux-setup.run --appimage-extract
```

Ao final, a pasta `~/holyrics/squashfs-root` deve conter o `Holyrics.jar`.

### Etapa 5: JDK 8 ARM64 com JavaFX

```bash
cd ~
URL=$(wget -qO- "https://api.bell-sw.com/v1/liberica/releases?version-feature=8&bundle-type=jdk-full&os=linux&arch=arm&bitness=64&package-type=tar.gz&version-modifier=latest&fields=downloadUrl" | grep -o 'https://[^"]*\.tar\.gz' | head -1)
echo "$URL"

mkdir -p ~/jfxjdk
wget -O jdk.tar.gz "$URL"
tar xzf jdk.tar.gz -C ~/jfxjdk --strip-components=1
find ~/jfxjdk -name jfxrt.jar
```

O último comando precisa listar um arquivo `jfxrt.jar`. Se não listar, o JDK baixado não tem JavaFX.

### Etapa 6: executar

Em um terminal **dentro do desktop XFCE** (veja [Uso](#uso)):

```bash
cd ~/holyrics/squashfs-root
~/jfxjdk/bin/java -Dprism.order=sw -Xmx512m -jar Holyrics.jar
```

## Scripts completos

Os mesmos arquivos do repositório, aqui para copiar sem clonar. Salve os três **na mesma pasta**.

<details>
<summary><b><code>install-termux.sh</code></b> — roda no Termux</summary>

```bash
#!/data/data/com.termux/files/usr/bin/bash
# =============================================================================
# install-termux.sh  —  roda no TERMUX (não dentro do Ubuntu)
#
# 1. Instala os pacotes do Termux (X11, proot-distro, pulseaudio)
# 2. Instala o Ubuntu via proot-distro
# 3. Executa install-ubuntu.sh dentro do Ubuntu
# 4. Copia o start-holyrics.sh para a sua pasta home
#
# Uso:  bash install-termux.sh
# Sem VLC (economiza espaço):  INSTALL_VLC=0 bash install-termux.sh
# =============================================================================
set -e

DISTRO="ubuntu"
DIR="$(cd "$(dirname "$0")" && pwd)"
INSTALL_VLC="${INSTALL_VLC:-1}"

log() { echo -e "\n\033[1;32m>>\033[0m $*"; }
die() { echo -e "\033[1;31mERRO:\033[0m $*" >&2; exit 1; }

[ -f "$DIR/install-ubuntu.sh" ] || die "install-ubuntu.sh deve estar na mesma pasta deste script."
[ "$(uname -m)" = "aarch64" ] || echo "Aviso: arquitetura $(uname -m); o projeto foi feito para aarch64."

log "[1/4] Pacotes do Termux"
pkg update -y
pkg install -y x11-repo
pkg install -y termux-x11-nightly proot-distro pulseaudio wget procps

log "[2/4] Ubuntu (proot-distro)"
if [ -d "$PREFIX/var/lib/proot-distro/installed-rootfs/$DISTRO" ]; then
  echo "Ubuntu já instalado, pulando."
else
  proot-distro install "$DISTRO"
fi

log "[3/4] Configurando o Ubuntu e instalando o Holyrics"
# Se você liberou o acesso ao armazenamento (termux-setup-storage), a pasta
# Downloads do Android fica disponível em /mnt/downloads dentro do Ubuntu.
# Assim você pode colocar o instalador .run lá, se preferir não baixar pelo script.
BIND_ARGS=()
if [ -d "$HOME/storage/downloads" ]; then
  BIND_ARGS+=(--bind "$HOME/storage/downloads:/mnt/downloads")
fi

proot-distro login "$DISTRO" --shared-tmp \
  --bind "$DIR:/mnt/scripts" "${BIND_ARGS[@]}" \
  -- env INSTALL_VLC="$INSTALL_VLC" bash /mnt/scripts/install-ubuntu.sh

log "[4/4] Script de inicialização"
cp "$DIR/start-holyrics.sh" "$HOME/start-holyrics.sh"
chmod +x "$HOME/start-holyrics.sh"

cat <<'MSG'

=====================================================================
 Instalação concluída.

 Antes de iniciar, instale o app Termux:X11 (F-Droid ou GitHub),
 se ainda não tiver.

 Para abrir o Holyrics:
     bash ~/start-holyrics.sh
=====================================================================
MSG
```

</details>

<details>
<summary><b><code>install-ubuntu.sh</code></b> — roda dentro do Ubuntu (chamado pelo anterior)</summary>

```bash
#!/bin/bash
# =============================================================================
# install-ubuntu.sh  —  roda DENTRO do Ubuntu (proot-distro)
# Normalmente chamado pelo install-termux.sh, mas pode ser rodado à mão:
#     proot-distro login ubuntu --shared-tmp
#     bash install-ubuntu.sh
#
# O que faz:
#   1. Instala dependências (XFCE, GTK, VLC, qemu-user)
#   2. Habilita a arquitetura amd64 (necessária só para extrair o instalador x86)
#   3. Baixa o instalador oficial do Holyrics e extrai (AppImage) via qemu
#   4. Instala um JDK 8 ARM64 COM JavaFX (BellSoft Liberica Full, ou Azul Zulu FX)
#   5. Cria o launcher ~/holyrics.sh
# =============================================================================
set -e
export DEBIAN_FRONTEND=noninteractive

HOLY_DIR="$HOME/holyrics"
JDK_DIR="$HOME/jfxjdk"
HOLY_URL="https://holyrics.com.br/download/app/download-setup-linux.php"
INSTALL_VLC="${INSTALL_VLC:-1}"

log()  { echo -e "\n\033[1;32m>>\033[0m $*"; }
warn() { echo -e "\033[1;33m!!\033[0m $*"; }
die()  { echo -e "\033[1;31mERRO:\033[0m $*" >&2; exit 1; }

apt_try() {
  for p in "$@"; do
    if apt-get install -y "$p"; then return 0; fi
  done
  die "Não foi possível instalar nenhum destes pacotes: $*"
}

[ "$(id -u)" -eq 0 ] || die "Rode como root dentro do Ubuntu do proot-distro."
[ "$(uname -m)" = "aarch64" ] || warn "Arquitetura $(uname -m): o projeto foi feito para aarch64."

# -----------------------------------------------------------------------------
log "[1/6] Pacotes base"
apt-get update
apt-get install -y wget ca-certificates file unzip procps gnupg \
  xfce4 dbus-x11 fonts-dejavu libgl1 libxtst6 libxxf86vm1 qemu-user
# Os nomes mudaram com a transição t64 do Ubuntu; tenta os dois.
apt_try libgtk-3-0t64 libgtk-3-0
apt_try libasound2t64 libasound2
if [ "$INSTALL_VLC" = "1" ]; then
  apt-get install -y vlc || warn "Falha ao instalar o VLC (opcional), seguindo."
fi

# -----------------------------------------------------------------------------
log "[2/6] Arquitetura amd64 (para executar o instalador x86 via qemu)"
dpkg --add-architecture amd64
CODENAME="$(. /etc/os-release; echo "$VERSION_CODENAME")"

# Restringe as fontes existentes a arm64 para o apt não procurar pacotes
# arm64 nos espelhos amd64 (e vice-versa).
if [ -f /etc/apt/sources.list.d/ubuntu.sources ]; then
  grep -q '^Architectures:' /etc/apt/sources.list.d/ubuntu.sources || \
    sed -i '/^Types:/a Architectures: arm64' /etc/apt/sources.list.d/ubuntu.sources
elif [ -f /etc/apt/sources.list ]; then
  grep -q 'arch=' /etc/apt/sources.list || \
    sed -i 's/^deb /deb [arch=arm64] /' /etc/apt/sources.list
fi

cat > /etc/apt/sources.list.d/amd64.list <<EOF
deb [arch=amd64] http://archive.ubuntu.com/ubuntu $CODENAME main universe
deb [arch=amd64] http://archive.ubuntu.com/ubuntu $CODENAME-updates main universe
deb [arch=amd64] http://security.ubuntu.com/ubuntu $CODENAME-security main universe
EOF

# Avisos "configured multiple times" do apt são inofensivos.
apt-get update || warn "apt update retornou erro; tentando seguir."
apt-get install -y libc6:amd64 libstdc++6:amd64 zlib1g:amd64

QEMU="$(command -v qemu-x86_64 || command -v qemu-x86_64-static || true)"
[ -n "$QEMU" ] || die "qemu-x86_64 não encontrado após instalar qemu-user."

# -----------------------------------------------------------------------------
log "[3/6] Instalador do Holyrics"
mkdir -p "$HOLY_DIR"
cd "$HOLY_DIR"

SETUP="$(ls -1 "$HOLY_DIR"/Holyrics-linux-setup*.run /mnt/downloads/Holyrics-linux-setup*.run 2>/dev/null | head -1 || true)"
if [ -z "$SETUP" ]; then
  echo "Baixando de $HOLY_URL (~250 MB)..."
  wget --show-progress -O "$HOLY_DIR/Holyrics-linux-setup.run" "$HOLY_URL" \
    || die "Falha no download. Baixe o instalador Linux em https://holyrics.com.br/download.html e coloque em $HOLY_DIR (ou em Downloads, com termux-setup-storage)."
  SETUP="$HOLY_DIR/Holyrics-linux-setup.run"
elif [ "$(dirname "$SETUP")" != "$HOLY_DIR" ]; then
  cp "$SETUP" "$HOLY_DIR/"
  SETUP="$HOLY_DIR/$(basename "$SETUP")"
fi
echo "Usando: $SETUP"
file "$SETUP" | grep -q "ELF 64-bit" || die "O arquivo baixado não parece ser o instalador Linux (ELF). Baixe manualmente."
chmod +x "$SETUP"

# -----------------------------------------------------------------------------
log "[4/6] Extraindo o AppImage (sem FUSE) via qemu"
if [ -f "$HOLY_DIR/squashfs-root/Holyrics.jar" ]; then
  echo "Já extraído, pulando."
else
  rm -rf "$HOLY_DIR/squashfs-root"
  "$QEMU" -L / "$SETUP" --appimage-extract > /dev/null
fi
[ -f "$HOLY_DIR/squashfs-root/Holyrics.jar" ] || die "Holyrics.jar não encontrado após extrair."

# -----------------------------------------------------------------------------
log "[5/6] JDK 8 ARM64 com JavaFX"
# O Holyrics exige JavaFX 8. O OpenJDK 8 do Ubuntu NÃO traz JavaFX, e o JRE
# x86 embutido no instalador não roda no ARM. Por isso usamos um JDK 8 "Full".
has_jfx() { find "$JDK_DIR" -name jfxrt.jar 2>/dev/null | grep -q .; }

if has_jfx && [ -x "$JDK_DIR/bin/java" ]; then
  echo "JDK com JavaFX já instalado, pulando."
else
  echo "Consultando BellSoft..."
  U_BELL="$(wget -qO- "https://api.bell-sw.com/v1/liberica/releases?version-feature=8&bundle-type=jdk-full&os=linux&arch=arm&bitness=64&package-type=tar.gz&version-modifier=latest&fields=downloadUrl" | grep -o 'https://[^"]*\.tar\.gz' | head -1 || true)"
  echo "  BellSoft: [${U_BELL}]"
  echo "Consultando Azul..."
  U_AZUL="$(wget -qO- "https://api.azul.com/metadata/v1/zulu/packages/?java_version=8&os=linux&arch=aarch64&archive_type=tar.gz&java_package_type=jdk&javafx_bundled=true&latest=true&release_status=ga&page_size=1" | grep -o 'https://[^"]*\.tar\.gz' | head -1 || true)"
  echo "  Azul:     [${U_AZUL}]"

  rm -rf "$JDK_DIR"; mkdir -p "$JDK_DIR"
  for U in "$U_BELL" "$U_AZUL"; do
    [ -z "$U" ] && continue
    echo "Baixando $U"
    rm -f "$HOME/jdk.tar.gz"
    wget --show-progress -O "$HOME/jdk.tar.gz" "$U" || continue
    tar xzf "$HOME/jdk.tar.gz" -C "$JDK_DIR" --strip-components=1 || continue
    if has_jfx; then break; fi
    echo "Pacote sem JavaFX, tentando o próximo."
    rm -rf "$JDK_DIR"; mkdir -p "$JDK_DIR"
  done
  rm -f "$HOME/jdk.tar.gz"
  has_jfx || die "Nenhum JDK 8 com JavaFX pôde ser instalado. Veja o README (seção Solução de problemas)."
fi
"$JDK_DIR/bin/java" -version

# -----------------------------------------------------------------------------
log "[6/6] Criando o launcher ~/holyrics.sh"
cat > "$HOME/holyrics.sh" <<'EOL'
#!/bin/bash
# -Dprism.order=sw : renderização JavaFX por software (sem GPU no proot)
export DISPLAY="${DISPLAY:-:0}"
cd "$HOME/holyrics/squashfs-root"
exec "$HOME/jfxjdk/bin/java" -Dprism.order=sw -Xmx512m -jar Holyrics.jar "$@"
EOL
chmod +x "$HOME/holyrics.sh"

log "Concluído dentro do Ubuntu."
```

</details>

<details>
<summary><b><code>start-holyrics.sh</code></b> — roda no Termux, abre o Holyrics</summary>

```bash
#!/data/data/com.termux/files/usr/bin/bash
# =============================================================================
# start-holyrics.sh  —  roda no TERMUX
# Sobe o servidor X (Termux:X11), o áudio (PulseAudio), o desktop XFCE no Ubuntu
# e abre o Holyrics.
#
# Uso:  bash ~/start-holyrics.sh
# =============================================================================
DISTRO="ubuntu"

# Áudio (opcional; falha silenciosa se já estiver rodando)
pulseaudio --start --exit-idle-time=-1 \
  --load="module-native-protocol-tcp auth-ip-acl=127.0.0.1 auth-anonymous=1" 2>/dev/null || true

# Servidor X
if ! pgrep -f "termux-x11 :0" > /dev/null 2>&1; then
  termux-x11 :0 > /dev/null 2>&1 &
  sleep 2
fi

# Abre o app Termux:X11 (se não abrir sozinho, abra manualmente)
am start --user 0 -n com.termux.x11/com.termux.x11.MainActivity > /dev/null 2>&1 \
  || echo "Abra o app Termux:X11 manualmente."
sleep 2

# Desktop + Holyrics dentro do Ubuntu
proot-distro login "$DISTRO" --shared-tmp -- bash -c '
  export DISPLAY=:0 PULSE_SERVER=127.0.0.1
  if ! pgrep -x xfwm4 > /dev/null 2>&1; then
    dbus-launch --exit-with-session startxfce4 > /tmp/xfce.log 2>&1 &
    sleep 6
  fi
  exec "$HOME/holyrics.sh"
'
```

</details>

## Solução de problemas

| Sintoma | Causa | Solução |
|---|---|---|
| `Unable to locate package openjdk-8-jre` ou `The program java is not installed` | O comando foi executado no **Termux** (`~ $`) e não no Ubuntu | Entre com `proot-distro login ubuntu --shared-tmp` e repita no prompt `root@localhost:~#` |
| `required file not found` ao executar o `.run` | Binário x86_64 num sistema ARM | Execute com `qemu-x86_64 -L / ./arquivo.run ...` e confirme que `libc6:amd64` está instalado |
| `Package 'qemu-user-static' has no installation candidate` | O pacote virou virtual nas versões novas do Ubuntu | Instale `qemu-user` |
| `error loading libfuse.so.2` / `AppImages require FUSE to run` | O proot não tem FUSE | Use `--appimage-extract` (os scripts já usam) |
| `qemu: no user program specified` | Faltou a barra depois de `-L` | O correto é `qemu-x86_64 -L / ./arquivo.run` |
| `NoClassDefFoundError: javafx/application/Platform` | O Java em uso não tem JavaFX | Confira com `find ~/jfxjdk -name jfxrt.jar` e execute com `~/jfxjdk/bin/java`, não com o `java` do sistema |
| `wget` retorna 404 ao baixar o JDK | A BellSoft mudou o padrão dos nomes de arquivo, e o repositório apt dela para ARM64 instala só o JDK **sem** JavaFX | Use a consulta à API (Etapa 5) ou baixe em [bell-sw.com/pages/downloads](https://bell-sw.com/pages/downloads): Java 8, Linux, ARM 64 bit, pacote **Full**, tar.gz. Extraia em `~/jfxjdk` com `--strip-components=1` |
| Avisos `Target Packages ... is configured multiple times` | Fontes arm64 e amd64 do apt coexistindo | Inofensivo; pode ignorar |
| Janela preta, travamentos ou lentidão | Renderização por software e pouca memória | Feche outros apps, reduza a resolução no Termux:X11 e mantenha `-Dprism.order=sw` |
| `UnsatisfiedLinkError` (SQLite, JNA) | Biblioteca nativa sem versão ARM64 | Abra um problema (issue) com o log completo; em outra versão do Holyrics pode ser preciso trocar a biblioteca |

## Limitações conhecidas

- **Sem aceleração gráfica:** o JavaFX roda por software, então animações pesadas e vídeo podem ficar lentos.
- **Segunda tela:** o Termux:X11 expõe uma tela só, enquanto o Holyrics normalmente projeta numa saída secundária. Para projetar, pode ser preciso espelhar a tela do aparelho ou usar os recursos de transmissão e acesso remoto do próprio Holyrics (o aplicativo oficial para Android e iOS funciona como controle remoto).
- **Vídeo e áudio:** o VLC dentro do proot é limitado e não foi testado a fundo.
- **Atualizações:** a atualização automática do Holyrics pode não funcionar, pois a pasta é uma extração do AppImage. Para atualizar, apague `~/holyrics/squashfs-root` e rode `install-ubuntu.sh` com o novo instalador.

## Testado em

| Item | Valor |
|---|---|
| Holyrics | 2.30.0 (Linux) |
| Ubuntu (proot-distro) | 26.04, aarch64 |
| JDK | Java 8 com JavaFX (BellSoft Liberica Full ou Azul Zulu FX), aarch64 |
| Aparelho e versão do Android | Tablet AJ-C57 Android 13 |

## Estrutura do repositório

```text
.
├── install-termux.sh    # Termux: pacotes, Ubuntu; chama o install-ubuntu.sh
├── install-ubuntu.sh    # Ubuntu: dependências, Holyrics e JDK com JavaFX
├── start-holyrics.sh    # Termux: abre X11, XFCE e o Holyrics
└── README.md
```

## Contribuindo

Encontrou um erro ou fez funcionar em outro aparelho? Abra um problema (*issue*) informando o modelo, a versão do Android, a versão do Holyrics e o texto completo do erro. Correções via *pull request* são bem-vindas.

## Licença e avisos

Os scripts e este guia podem ser usados livremente. Adicione ao repositório o arquivo de licença de sua preferência (por exemplo, MIT).

O Holyrics, o VLC, o JDK e os demais programas citados pertencem aos respectivos autores e seguem as próprias licenças.
