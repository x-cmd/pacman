# x-cmd pacman Repository

> `https://www.x-cmd.com/pacman/` — an Arch Linux (pacman) package repository
> hosting the official **x-cmd** package.

This repository is published verbatim under `https://www.x-cmd.com/pacman/`.
Add it as a pacman repository and install x-cmd natively on Arch Linux (and
Arch derivatives).

The package is built and released upstream at
[x-cmd/release](https://github.com/x-cmd/release); this repo only mirrors the
`.pkg.tar.zst` artifact and maintains the `x-cmd.db` / `x-cmd.files` databases.

This self-hosted pacman repo **complements** the [x-cmd AUR package](https://aur.archlinux.org/packages/x-cmd)
(the primary Arch discovery channel) — it serves users who prefer a signed,
self-hosted repo or who disable the AUR.


## 能装什么

| 包 | 版本 | 架构 | 干什么 |
| --- | --- | --- | --- |
| `x-cmd` | 0.9.9 | all | x-cmd 本体：一千多个命令行工具的引导器（POSIX shell 库） |
| `spinip` | 0.4.1 | amd64 / arm64 | 把最快的边缘 IP 钉进 `/etc/hosts`（零守护进程的 Zig CLI） |
| `token-actuary` | 0.1.2 | amd64 / arm64 | 审计 LLM API 的 token 与用量 |
| `zhhz` | 0.8.4 | amd64 / arm64 | 简繁转换（纯 Rust 重写的 OpenCC） |

```sh
sudo pacman -S x-cmd          # 本体
sudo pacman -S spinip         # 钉 IP
sudo pacman -S token-actuary  # token 审计
sudo pacman -S zhhz           # 简繁转换
```

装指定版本（索引里留着历史版本）：

```sh
sudo pacman -S spinip=0.3.0
```

## 怎么用

- **x-cmd**（POSIX shell 库）：新 shell 里直接 `x --version`；当前 shell 里先
  `. ~/.x-cmd.root/X`，之后 `x <命令>` 能调用上千个工具（`x gh`、`x jq`、`x curl`）。
- **spinip**：零守护进程，测速后把最快的边缘 IP 写进 `/etc/hosts`（会改 hosts，需 root）。
- **token-actuary**：`token-actuary --help` 看用法。
- **zhhz**：`zhhz --from cn-s --to cn-tw <<< '简体中文'` → `簡體中文`。

---

## Install (Arch Linux)

Trust the signing key first (the database is signed):

```sh
sudo pacman-key --init
curl -fsSL https://www.x-cmd.com/pacman/keys/x-cmd-official-signkey.asc \
  -o /tmp/x-cmd-signkey.asc
sudo pacman-key --add /tmp/x-cmd-signkey.asc
sudo pacman-key --lsign-key 090ECB93E0F23E2E2977B60DA3C6C63357E361B5
```

Then add the repository to `/etc/pacman.conf` (the database must verify):

```sh
sudo tee -a /etc/pacman.conf >/dev/null <<'EOF'

[x-cmd]
Server = https://www.x-cmd.com/pacman/
SigLevel = Required
EOF
```

Then install:

```sh
sudo pacman -Sy
sudo pacman -S x-cmd
```

Verify:

```sh
x --version
```

`SigLevel = Optional TrustAll` accepts the currently-unsigned package while
pacman still verifies its checksum against `x-cmd.db` ("checking package
integrity"). Once a PGP key is published, switch to
`SigLevel = Required DatabaseOptional` and install the key with `pacman-key`.


## What you can install

| 包 | 版本 | 架构 | What it does |
| --- | --- | --- | --- |
| `x-cmd` | 0.9.9 | all | x-cmd itself: 一千多个命令行工具的引导器（POSIX shell 库） |
| `spinip` | 0.4.1 | amd64 / arm64 | Speed-pin the fastest edge IPs into `/etc/hosts` (a zero-daemon Zig CLI) |
| `token-actuary` | 0.1.2 | amd64 / arm64 | Audit LLM API tokens and usage |
| `zhhz` | 0.8.4 | amd64 / arm64 | Simplified/Traditional Chinese conversion (a pure-Rust OpenCC reimplementation) |

```sh
sudo pacman -S x-cmd          # the toolkit itself
sudo pacman -S spinip         # pin the fastest IPs
sudo pacman -S token-actuary  # token audit
sudo pacman -S zhhz           # Chinese conversion
```

A specific version (the index keeps history):

```sh
sudo pacman -S spinip=0.3.0
```

## How to use it

- **x-cmd** (a POSIX shell library): `x --version` in a new shell; in the current one
  run `. ~/.x-cmd.root/X` first, then `x <command>` reaches a thousand tools
  (`x gh`, `x jq`, `x curl`).
- **spinip**: zero daemon — benchmarks the edge endpoints and writes the fastest into
  `/etc/hosts` (it modifies hosts, so it needs root).
- **token-actuary**: see `token-actuary --help`.
- **zhhz**: `zhhz --from cn-s --to cn-tw <<< '简体中文'` → `簡體中文`.

---

## Repository layout

pacman uses the `Server` URL literally — no `$arch` is appended unless you
write `$arch`. Because the x-cmd package is `Architecture: any`, a **flat**
layout serves every architecture:

```
.
├── x-cmd_0.9.9_all.pkg.tar.zst   # the package
├── x-cmd.db                       # sync database (real file; pacman fetches <db>.db)
├── x-cmd.db.tar.gz                #   (same content, repo-add's canonical name)
├── x-cmd.files                    # files database (enables `pacman -Fl x-cmd`)
└── x-cmd.files.tar.gz
```

`x-cmd.db` and `x-cmd.files` are kept as **real files** (not the symlinks
`repo-add` produces) so static file hosts that don't follow symlinks still
serve them.

---

## Adding a new release

1. Drop the new `.pkg.tar.zst` at the repo root (remove superseded ones), then
   regenerate the databases with `repo-add`. macOS has no pacman tooling, and
   `repo-add` needs `bsdtar` + `zstd`, so run it through a Debian container
   (which packages Arch's pacman manager as `pacman-package-manager`):

   ```sh
   docker run --rm -v "$PWD:/repo" debian:latest bash -lc '
     set -e
     apt-get update -qq
     apt-get install -y -qq pacman-package-manager zstd libarchive-tools >/dev/null
     cd /repo
     repo-add -R x-cmd.db.tar.gz x-cmd_*_all.pkg.tar.zst
     cp x-cmd.db.tar.gz   x-cmd.db      # static-host safe (replace symlink)
     cp x-cmd.files.tar.gz x-cmd.files
   '
   ```

   On a real Arch system it is just `repo-add -R x-cmd.db.tar.gz *.pkg.tar.zst`
   (`bsdtar`/`zstd` are preinstalled).

2. Commit the new `.pkg.tar.zst`, `x-cmd.db[.tar.gz]`, and
   `x-cmd.files[.tar.gz]`, then push. The site refreshes from this branch.

---

## Notes

- **Unsigned phase.** The package is not PGP-signed yet, hence
  `SigLevel = Optional TrustAll`. pacman still verifies the package checksum
  against `x-cmd.db`. Publish a key + sign packages to move to
  `Required DatabaseOptional`.
- **Flat, any-arch.** `Architecture: any` → one package + one `x-cmd.db`
  serves x86_64, aarch64, etc. No per-arch split needed.
- Build provenance and source live in
  [x-cmd/release](https://github.com/x-cmd/release).
- Companion repositories: [x-cmd/rpm](https://github.com/x-cmd/rpm) (`/rpm/`),
  [x-cmd/deb](https://github.com/x-cmd/deb) (`/deb/`),
  [x-cmd/apk](https://github.com/x-cmd/apk) (`/apk/`). Arch users may also
  prefer the [AUR package](https://aur.archlinux.org/packages/x-cmd).
