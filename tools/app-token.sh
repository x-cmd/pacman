#!/bin/sh
# GitHub App 的 installation access token —— **不用任何第三方 action**。
#
# 为什么要它：signer 仓（x-cmd/rpm 等）要把**签好的包**传回工厂仓
# （x-cmd-pkgbuild/<pkg> 的 release）。那是**跨 org** 的写权限 ——
# 仓库自带的 GITHUB_TOKEN 只对自己的仓有效 ⇒ 只能用 App。
#
# 流程（GitHub 官方那三步）：
#   1) 用 App 的私钥签一个 JWT（RS256，iss = App 的 client id）
#   2) 用 JWT 问 /repos/<owner>/<repo>/installation 拿 installation id
#   3) 用 JWT 换 installation access token（只对那个仓有效）
#
# 用法：
#   APP_CLIENT_ID=… APP_PRIVATE_KEY="$(cat key.pem)" \
#     tools/app-token.sh x-cmd-pkgbuild/spinip
#     → 打印 token
#
# 私钥只从环境变量来，落地文件用完立刻删（umask 077 + trap）。
set -eu

APP_ID="${APP_CLIENT_ID:?缺少 APP_CLIENT_ID（App 的 client id）}"
KEY="${APP_PRIVATE_KEY:?缺少 APP_PRIVATE_KEY（App 的私钥 PEM）}"
REPO="${1:?用法：app-token.sh <owner/repo>}"
MODE="${2:-token}"          # token | installation

WORK="$(mktemp -d)"
cleanup() { rm -rf "$WORK"; }
trap cleanup EXIT
umask 077

printf '%s' "$KEY" > "$WORK/key.pem"

b64url() {
    openssl base64 -A | tr '+/' '-_' | tr -d '='
}

# 1) JWT
now=$(date +%s)
header=$(printf '{"alg":"RS256","typ":"JWT"}' | b64url)
payload=$(printf '{"iat":%s,"exp":%s,"iss":"%s"}' "$((now - 60))" "$((now + 540))" "$APP_ID" | b64url)
signing_input="$header.$payload"
printf '%s' "$signing_input" > "$WORK/jwt-input"
openssl dgst -sha256 -sign "$WORK/key.pem" -out "$WORK/jwt-sig" "$WORK/jwt-input"
sig=$(b64url < "$WORK/jwt-sig")
jwt="$signing_input.$sig"

gh_api() {
    curl -fsSL -H "Authorization: Bearer $jwt" \
        -H "Accept: application/vnd.github+json" \
        -H "X-GitHub-Api-Version: 2022-11-28" "$@"
}

# 2) installation id
inst=$(gh_api "https://api.github.com/repos/$REPO/installation" \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')

# 2.5) 要看安装信息（权限）就到此为止
if [ "$MODE" = "installation" ]; then
    gh_api "https://api.github.com/app/installations/$inst" \
        | python3 -c '
import json, sys
d = json.load(sys.stdin)
print("installation id:", d["id"])
print("account:", d["account"]["login"])
print("permissions:", json.dumps(d.get("permissions", {}), ensure_ascii=False))
print("events:", d.get("events"))
'
    exit 0
fi

# 3) installation access token
token=$(curl -fsSL -X POST \
    -H "Authorization: Bearer $jwt" \
    -H "Accept: application/vnd.github+json" \
    -H "X-GitHub-Api-Version: 2022-11-28" \
    "https://api.github.com/app/installations/$inst/access_tokens" \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["token"])')

[ -n "$token" ] || { echo "换不到 token" >&2; exit 1; }
printf '%s\n' "$token"
