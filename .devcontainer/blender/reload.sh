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
