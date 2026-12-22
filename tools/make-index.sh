#!/bin/sh
# 生成 pacman 索引：x-cmd.db.tar.gz / x-cmd.files.tar.gz
#
# repo-add 在 arch 容器里跑（镜像按 digest 固定 —— tag 是能动的）。
# 注意：repo-add 是**往现有 db 上追加**的，删掉的包会留残条目 → 先删干净再重建。
set -e
cd "$(dirname "$0")/.."

ARCH_IMAGE="quay.io/archlinux/archlinux@sha256:9e70a357f286398a4858b8105744945d59a4000270ecf54bae6312732933ca7f"

docker run --rm -v "$PWD:/repo" "$ARCH_IMAGE" sh -c '
    cd /repo
    rm -f x-cmd.db x-cmd.db.tar.gz x-cmd.files x-cmd.files.tar.gz
    repo-add x-cmd.db.tar.gz *.pkg.tar.zst
    ln -sf x-cmd.db.tar.gz x-cmd.db
    ln -sf x-cmd.files.tar.gz x-cmd.files
'

echo "  x-cmd.db.tar.gz / x-cmd.files.tar.gz"
