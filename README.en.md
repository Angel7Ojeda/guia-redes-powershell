# Windows PowerShell networking command guide (in Spanish)

[![Build and test](../../actions/workflows/compilar.yml/badge.svg)](../../actions/workflows/compilar.yml)
[![License: CC BY-NC-SA 4.0](https://img.shields.io/badge/license-CC%20BY--NC--SA%204.0-lightgrey.svg)](LICENSE)

This repository contains a **Spanish-language** reference manual (64 pages, written in LaTeX) for working with the local network from **Windows PowerShell 5.1 and PowerShell 7** on Windows 10 and Windows 11.

**[Download the latest PDF](../../releases/latest/download/guia-redes-powershell.pdf)** · [Ready-to-download scripts](scripts/README.md) · [All releases](../../releases) · [Versión en español](README.md)

## What it covers

Local configuration (local and public IP, gateway, routes, DNS, network profile, DHCP), device discovery (neighbor cache and asynchronous subnet sweep), device identification (reverse DNS, NetBIOS, MAC vendor lookup, randomized MACs, open services), router access over the web panel and SSH, blocking devices with Windows Firewall, advanced diagnostics (ports and processes, TCP tests, MTU, DNS, Wi-Fi profiles, traffic, `pktmon`, Wake-on-LAN) and a chapter on Wi-Fi speed and security (signal in dBm, channel congestion, real throughput, bufferbloat, Windows settings, saved-profile audit and router settings). It ends with a full network inventory script, a quick reference and a troubleshooting table.

Each of the 104 command blocks states whether it runs in a normal console or requires an elevated (Administrator) one. The 29 standalone scripts and multi-line tools are also available ready to download in [`scripts/`](scripts/README.md) (generated directly from the LaTeX source). Labels, commands and quoted messages were verified on a real Windows 11 machine (Spanish locale) with PowerShell 5.1 and 7; see [`docs/auditoria.md`](docs/auditoria.md).

## Building

```bash
sudo apt install make latexmk texlive-latex-recommended texlive-latex-extra \
    texlive-fonts-recommended texlive-lang-spanish lmodern \
    poppler-utils python3 python3-pdfminer
make            # build/guia-redes-powershell.pdf
make scripts    # regenerate scripts/ from the LaTeX source
make test       # smoke test of the PDF, blocks and scripts
```

On Windows, `tests\smoke.ps1` checks the syntax of every block in the running PowerShell version and, with PSScriptAnalyzer, compatibility between 5.1 and 7. `tests\pruebas-guia-red.ps1` runs the blocks on a real machine.

Pushing a `vX.Y.Z` tag publishes a release with the PDF, the `scripts/` ZIP bundle and their SHA-256 checksums.

## License

The guide and its documentation are licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/); selling copies or any other commercial use requires the author's prior written permission. The code (`Makefile`, `latexmkrc`, `scripts/`, `tests/`, `docs/verificacion/scripts` and `.github/`) is MIT-licensed. See [`LICENSE`](LICENSE).

## Author

Angel David Ojeda Peralta · [GitHub](https://github.com/Angel7Ojeda)
