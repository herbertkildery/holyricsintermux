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
