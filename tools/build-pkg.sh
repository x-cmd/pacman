#!/bin/sh
# 打一个 .pkg.tar.zst（pacman 包）并加入仓库 db。
#
# 用法（在 arch 容器里跑，容器架构要跟目标架构一致）：
#   build-pkg.sh <包名> <版本> <架构> <上游二进制 URL> <sha256> <输出目录> <db 名>
#
#   包名      zhhz
#   版本      0.8.4          （pacman 的 pkgver 不带 -r0）
#   架构      x86_64 | aarch64
#   上游      release 里的二进制 URL（musl 静态产物）
#   sha256    上游二进制的校验和
#   输出目录  dist/
#   db 名     x-cmd.db        （db 文件名前缀）
#
# 产物名：<包名>-<版本>-<pkgrel>-<架构>.pkg.tar.zst
#
# 注意：pacman 的 db 里 %FILENAME% 是**相对路径** —— 客户端按
# "Server URL + %FILENAME%" 取包。所以包必须出现在 Server 指向的
# 目录里；本站由 worker 把 release 资产映射到那个路径。
set -e

name="$1"; version="$2"; arch="$3"; url="$4"; sha="$5"; out="$6"; db="$7"

for v in "$name" "$version" "$arch" "$url" "$sha" "$out" "$db"; do
  [ -n "$v" ] || { echo "用法：build-pkg.sh <包名> <版本> <架构> <URL> <sha256> <输出目录> <db 名>" >&2; exit 1; }
done

# 输出目录转绝对路径 —— 脚本内部会 cd，相对路径会失效
case "$out" in
  /*) ;;
  *) out="$PWD/$out" ;;
esac

# repo-add 只能在宿主架构上跑
host_arch=$(uname -m)
case "$arch" in
  x86_64) [ "$host_arch" = "x86_64" ] || { echo "架构不匹配：宿主 $host_arch，要打 $arch" >&2; exit 1; } ;;
  aarch64) [ "$host_arch" = "aarch64" ] || { echo "架构不匹配：宿主 $host_arch，要打 $arch" >&2; exit 1; } ;;
esac

WORK=/work
rm -rf "$WORK"
mkdir -p "$WORK/pkg/usr/bin" "$WORK/out"

# 取上游二进制并校验
case "$url" in
  file://*)
    cp "${url#file://}" "$WORK/bin"
    ;;
  *)
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL -o "$WORK/bin" "$url"
    else
      wget -q -O "$WORK/bin" "$url"
    fi
    ;;
esac
echo "$sha  $WORK/bin" | sha256sum -c - >/dev/null || {
  echo "上游二进制校验和不符" >&2
  exit 1
}
cp "$WORK/bin" "$WORK/pkg/usr/bin/$name"

# .PKGINFO —— pacman 的包元信息
cat > "$WORK/pkg/.PKGINFO" <<INFO
pkgname = $name
pkgbase = $name
pkgver = $version-1
pkgdesc = $name
url = https://github.com/x-cmd
builddate = 0
packager = x-cmd
size = $(wc -c < "$WORK/bin")
arch = $arch
license = Apache-2.0
INFO

# 打成 .pkg.tar.zst
cd "$WORK/pkg"
bsdtar --zstd -cf "$WORK/out/${name}-${version}-1-${arch}.pkg.tar.zst" .PKGINFO usr

# 加入 db（repo-add 会算 %CSIZE/%ISIZE 与文件清单）
cd "$WORK/out"
repo-add "$db".tar.gz *.pkg.tar.zst >/dev/null 2>&1 || {
  echo "repo-add 失败" >&2
  exit 1
}

ls -la "$WORK/out"
