# Underchat Desktop

Aplicativo de atendimento Underchat para Ubuntu 64 bits. O download é gratuito e o uso requer uma conta Underchat.

[Baixar o instalador `.deb`](https://github.com/contatomaycon/underchat-desktop/releases/latest/download/Underchat-Ubuntu-amd64.deb)

## Instalação pelo arquivo

Baixe o arquivo `Underchat-Ubuntu-amd64.deb` e abra-o no instalador de aplicativos do Ubuntu. Para instalar pelo terminal, execute o comando abaixo na pasta do download, usando o nome do arquivo baixado.

```sh
sudo apt install ./Underchat-Ubuntu-amd64.deb
```

## Instalação via APT

Configure a fonte assinada do Underchat uma vez para instalar e receber atualizações pelo APT.

```sh
(
  set -e
  key_file=$(mktemp)
  trap 'rm -f "$key_file"' EXIT
  curl -fsSL 'https://contatomaycon.github.io/underchat-desktop/apt/underchat.asc' -o "$key_file"
  sudo install -D -m 0644 "$key_file" /etc/apt/keyrings/underchat.asc
  sudo tee /etc/apt/sources.list.d/underchat.sources >/dev/null <<'APT'
Types: deb
URIs: https://contatomaycon.github.io/underchat-desktop/apt
Suites: stable
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/underchat.asc
APT
  sudo apt-get update
  sudo apt-get install underchat
)
```

Fingerprint da chave de assinatura `EE59 9929 775A BB11 DC17  309A 846F BF30 ECDB 9F42`.

[Site da Underchat](https://underchat.com.br) · [Suporte](https://underchat.com.br/contato/) · [Privacidade](https://underchat.com.br/privacidade/)
