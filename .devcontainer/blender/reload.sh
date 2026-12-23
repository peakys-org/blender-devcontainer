# リポジトリのホットリロード
# Blender Extension のソースコードを直接置くローカルリポジトリ
REPOSITORY="${REPOSITORY:-/workspaces/development/repository/}"
REPO_ID="devcontainer"
# Blender の起動時に有効化する、ホットリロードを担う Extension (${REPOSITORY}hotload)
HOTLOAD_MODULE="bl_ext.${REPO_ID}.hotload"

init_repository(){
    mkdir -p "$REPOSITORY"
    local LIST
    # 一覧を取得できない場合は、登録済みのリポジトリを重複して追加しないよう何もしない。
    if ! LIST="$(blender/blender --command extension repo-list 2>/dev/null)"; then
        echo "error: failed to list extension repositories" >&2
        return 1
    fi
    if ! grep -q "^${REPO_ID}:" <<< "$LIST"; then
        blender/blender --command extension repo-add --name "$REPO_ID" --directory "$REPOSITORY" --source USER "$REPO_ID"
    elif ! grep -A3 "^${REPO_ID}:" <<< "$LIST" | grep -q "directory: \"$(realpath -m "$REPOSITORY")/\?\""; then
        echo "warning: repository '${REPO_ID}' does not point to ${REPOSITORY}" >&2
    fi
}

# Blender Lab の公式 MCP アドオン
# https://www.blender.org/lab/mcp-server/
# アドオンは起動時に 127.0.0.1:9876 で MCP ブリッジサーバーを自動で開始する。
# devcontainer とネットワークを共有しているため、devcontainer の MCP サーバー (.mcp.json) から localhost で接続できる。
# アドオンはオンラインアクセスが無効だと起動しないため、Blender は --online-mode で起動する。
MCP_REPO_ID="blender_lab"
MCP_REPO_URL="https://lab.blender.org/"
MCP_PACKAGE_ID="mcp"
MCP_MODULE="bl_ext.${MCP_REPO_ID}.${MCP_PACKAGE_ID}"

init_mcp_addon(){
    local LIST DIR
    if ! LIST="$(blender/blender --command extension repo-list 2>/dev/null)"; then
        echo "error: failed to list extension repositories" >&2
        return 1
    fi
    if ! grep -q "^${MCP_REPO_ID}:" <<< "$LIST"; then
        blender/blender --command extension repo-add --name "Blender Lab" --url "$MCP_REPO_URL" "$MCP_REPO_ID" || return 1
        LIST="$(blender/blender --command extension repo-list 2>/dev/null)" || return 1
    fi
    # 既にインストール済みなら、起動のたびにダウンロードしない。
    DIR="$(grep -A3 "^${MCP_REPO_ID}:" <<< "$LIST" | sed -n 's/^ *directory: "\(.*\)"$/\1/p')"
    if [ -n "$DIR" ] && [ -f "${DIR}/${MCP_PACKAGE_ID}/blender_manifest.toml" ]; then
        return 0
    fi
    # リモートリポジトリとの同期にはオンラインアクセスが必要。
    blender/blender --online-mode --command extension install "$MCP_PACKAGE_ID" --sync --enable
}
