# Holyrics no Termux (Android ARM64)

Guia e scripts para rodar o [Holyrics](https://holyrics.com.br/) (software de projeção de letras e versículos) no **Android, dentro do Termux**, mesmo com as incompatibilidades:

- o Holyrics é um programa **desktop** (Java 8 + JavaFX), distribuído para Windows, Linux x86_64 e Mac;
- o celular é **ARM64** e o Termux não tem interface gráfica nem Java 8 com JavaFX.

> **Projeto não oficial.** O Holyrics pertence à Lima Giran Ltda. Este repositório **não distribui o programa**: os scripts baixam o instalador do site oficial. Não há suporte do fabricante para este método.

---

## Como funciona

```
Android
 └─ Termux
     ├─ Termux:X11  (tela gráfica)
     └─ proot-distro → Ubuntu (ARM64)
          ├─ XFCE (desktop leve)
          ├─ qemu-user + libs amd64   → só para extrair o instalador x86 (.run)
          ├─ JDK 8 ARM64 com JavaFX   → BellSoft Liberica Full (ou Azul Zulu FX)
          └─ Holyrics.jar             → executado com o JDK ARM64
```

As peças-chave, e o motivo de cada uma:

| Problema | Solução |
|---|---|
| O instalador `.run` é um **AppImage x86_64** e não executa no ARM (`required file not found`) | `qemu-user` + bibliotecas `amd64` (multiarch) para rodar o instalador só uma vez |
| AppImage exige FUSE (`libfuse.so.2`), indisponível no proot | Extração com `--appimage-extract`, sem FUSE |
| O JRE embutido no instalador é x86 | Ignorado; o `Holyrics.jar` roda com um JDK ARM64 |
| `NoClassDefFoundError: javafx/application/Platform` | O OpenJDK 8 do Ubuntu **não traz JavaFX**; usa-se JDK 8 **"Full"** (Liberica Full ou Zulu FX) |
| Sem GPU no proot | `-Dprism.order=sw` (renderização JavaFX por software) |

---

## Requisitos

- Android com Termux **do F-Droid ou GitHub** (a versão da Play Store está desatualizada)
- App **[Termux:X11](https://github.com/termux/termux-x11)** instalado (APK)
- ~**3 GB livres** (Ubuntu + XFCE + JDK + Holyrics; o instalador sozinho tem ~250 MB)
- Internet para a instalação
- Dispositivo ARM64 (aarch64)

---

## Instalação rápida

No **Termux**:

```bash
pkg install -y git
git clone https://github.com/SEU_USUARIO/holyrics-termux.git
cd holyrics-termux
bash install-termux.sh
```

(Ou copie os 3 scripts `.sh` para uma mesma pasta e rode `bash install-termux.sh`.)

O script faz tudo: pacotes do Termux, Ubuntu, dependências, extração do Holyrics e JDK com JavaFX. Leva um bom tempo, dependendo da conexão.

Sem o VLC (economiza espaço):

```bash
INSTALL_VLC=0 bash install-termux.sh
```

### Usando um instalador já baixado

Se você já baixou o `Holyrics-linux-setup-*.run` e não quer baixar de novo, rode `termux-setup-storage` e coloque o arquivo em **Downloads** do Android. O script procura em `~/holyrics` e em `/mnt/downloads` (que é a pasta Downloads vista de dentro do Ubuntu).

---

## Uso

```bash
bash ~/start-holyrics.sh
```

O script inicia o Termux:X11, o PulseAudio, o XFCE e o Holyrics. Se o app Termux:X11 não abrir sozinho, abra-o manualmente.

Para abrir só o Holyrics com o desktop já rodando, dentro do Ubuntu:

```bash
proot-distro login ubuntu --shared-tmp
~/holyrics.sh
```

---

## Instalação manual (resumo dos passos)

Se preferir fazer à mão ou entender o que os scripts fazem:

**No Termux**

```bash
pkg update -y && pkg install -y x11-repo
pkg install -y termux-x11-nightly proot-distro pulseaudio wget procps
proot-distro install ubuntu
proot-distro login ubuntu --shared-tmp
```

**Dentro do Ubuntu** (prompt `root@localhost`, não `~ $`)

```bash
apt update
apt install -y wget ca-certificates file unzip procps gnupg xfce4 dbus-x11 \
  fonts-dejavu libgl1 libxtst6 libxxf86vm1 qemu-user libgtk-3-0t64 libasound2t64 vlc

# multiarch amd64, só para executar o instalador x86
dpkg --add-architecture amd64
# (adicione as fontes amd64 e restrinja as existentes a arm64; veja install-ubuntu.sh)
apt update
apt install -y libc6:amd64 libstdc++6:amd64 zlib1g:amd64

# baixar e extrair o instalador
mkdir -p ~/holyrics && cd ~/holyrics
wget -O Holyrics-linux-setup.run "https://holyrics.com.br/download/app/download-setup-linux.php"
chmod +x Holyrics-linux-setup.run
qemu-x86_64 -L / ./Holyrics-linux-setup.run --appimage-extract

# JDK 8 ARM64 com JavaFX (Liberica Full): veja install-ubuntu.sh para a consulta à API
# Depois:
cd ~/holyrics/squashfs-root
~/jfxjdk/bin/java -Dprism.order=sw -Xmx512m -jar Holyrics.jar
```

---

## Solução de problemas

**`Unable to locate package openjdk-8-jre` / `The program java is not installed` ao instalar pacotes**
Você está rodando o comando no **Termux** (prompt `~ $`) e não dentro do Ubuntu. Entre com `proot-distro login ubuntu --shared-tmp` (prompt `root@localhost:~#`).

**`required file not found` ao executar o `.run`**
É um binário x86_64 num sistema ARM. Rode via `qemu-x86_64 -L / ./arquivo.run ...` e confirme que `libc6:amd64` está instalado.

**`Package 'qemu-user-static' has no installation candidate`**
Em versões novas do Ubuntu o pacote virou virtual. Instale `qemu-user`.

**`dlopen(): error loading libfuse.so.2` / `AppImages require FUSE to run`**
Use `--appimage-extract` (o script já usa).

**`qemu: no user program specified`**
Faltou a barra depois do `-L`. Correto: `qemu-x86_64 -L / ./arquivo.run`.

**`NoClassDefFoundError: javafx/application/Platform`**
O Java em uso não tem JavaFX. Confira com `find ~/jfxjdk -name jfxrt.jar` e execute o Holyrics com `~/jfxjdk/bin/java`, não com o `java` do sistema.

**`wget` retorna 404 ao baixar o JDK**
A BellSoft mudou o padrão de nomes dos arquivos ao longo do tempo, e o repositório apt dela para ARM64 instala só o JDK **sem** JavaFX. Por isso o script consulta a API em vez de usar um link fixo. Se as duas APIs (BellSoft e Azul) falharem, baixe manualmente em https://bell-sw.com/pages/downloads (Java 8, Linux, ARM 64 bit, package **Full**, tar.gz), extraia em `~/jfxjdk` com `tar xzf arquivo.tar.gz -C ~/jfxjdk --strip-components=1` e confira o `jfxrt.jar`.

**Avisos `Target Packages ... is configured multiple times`**
Inofensivos; vêm das fontes amd64 e arm64 do apt coexistindo.

**Janela preta, travamentos ou lentidão**
Feche outros apps, reduza a resolução no Termux:X11 e mantenha `-Dprism.order=sw`.

**Erros de biblioteca nativa (`UnsatisfiedLinkError`, SQLite, JNA)**
O Holyrics traz `sqlite-jdbc` e `jna`. As versões usadas incluem binários ARM64 e funcionaram no teste, mas, se aparecerem erros desse tipo em outra versão do Holyrics, abra uma issue com o log.

---

## Limitações conhecidas

- **Sem aceleração gráfica**: JavaFX por software; animações pesadas e vídeo podem ficar lentos.
- **Segunda tela**: o Termux:X11 expõe uma tela só, e o Holyrics normalmente projeta numa saída secundária. Para projetar, pode ser necessário espelhar a tela ou usar os recursos de transmissão/acesso remoto do próprio Holyrics (o app oficial Android/iOS serve como controle remoto).
- **Vídeo/áudio**: o VLC dentro do proot é limitado; não foi testado a fundo.
- **Atualizações do Holyrics**: a atualização automática do programa pode não funcionar (o diretório é uma extração do AppImage). Para atualizar, apague `~/holyrics/squashfs-root` e rode `install-ubuntu.sh` com o novo instalador.

---

## Testado em

| Item | Valor |
|---|---|
| Holyrics | 2.30.0 (Linux) |
| Ubuntu (proot-distro) | 26.04, aarch64 |
| JDK | Java 8 com JavaFX (BellSoft Liberica Full / Azul Zulu FX), aarch64 |
| Aparelho / Android | _(preencha)_ |

---

## Estrutura do repositório

```
install-termux.sh    # roda no Termux: pacotes, Ubuntu e chama o próximo
install-ubuntu.sh    # roda no Ubuntu: dependências, Holyrics e JDK com JavaFX
start-holyrics.sh    # roda no Termux: sobe X11, XFCE e abre o Holyrics
```

## Licença

Os scripts e este guia podem ser usados livremente (sugestão: MIT). O Holyrics, o VLC, o JDK e demais softwares são de seus respectivos autores e seguem suas próprias licenças.
