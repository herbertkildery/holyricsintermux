# holyricsintermux
instalando a versão desktop do Holyrics em dispositivos móveis através do termux.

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
