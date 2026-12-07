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
