#!/bin/sh
# 生成 pacman 索引：x-cmd.db.tar.gz / x-cmd.files.tar.gz
#
# 用法：make-index.sh [包目录]
#   包目录默认是仓根；CI 里是「从 release 下载来的产物目录」（dist/pkgs）——
#   **包本体不进这个仓**，索引生成完由调用方清掉。
#
# repo-add 在 arch 容器里跑（镜像按 digest 固定 —— tag 是能动的）。
# 注意：repo-add 是**往现有 db 上追加**的，删掉的包会留残条目 → 先删干净再重建。
set -e
cd "$(dirname "$0")/.."

ARCH_IMAGE="quay.io/archlinux/archlinux@sha256:9e70a357f286398a4858b8105744945d59a4000270ecf54bae6312732933ca7f"

PKGDIR="${1:-$PWD}"
PKGDIR="$(cd "$PKGDIR" && pwd)"

# 挂载的源路径必须是绝对路径（相对路径 docker 会建成空目录 ⇒ 容器里找不到包）
docker run --rm -v "$PKGDIR:/pkgs" "$ARCH_IMAGE" sh -c '
    cd /pkgs
    rm -f x-cmd.db x-cmd.db.tar.gz x-cmd.files x-cmd.files.tar.gz
    repo-add x-cmd.db.tar.gz *.pkg.tar.zst
    ln -sf x-cmd.db.tar.gz x-cmd.db
    ln -sf x-cmd.files.tar.gz x-cmd.files
'

# 索引回仓根。客户端取的是 **x-cmd.db**（不是 .tar.gz）⇒ 给一份真文件
# （符号链接在 Pages 上不保证被发布）
cp "$PKGDIR"/x-cmd.db.tar.gz "$PKGDIR"/x-cmd.files.tar.gz .
cp "$PKGDIR"/x-cmd.db.tar.gz ./x-cmd.db
cp "$PKGDIR"/x-cmd.files.tar.gz ./x-cmd.files
ls -l x-cmd.db x-cmd.db.tar.gz x-cmd.db.sig 2>/dev/null || true
