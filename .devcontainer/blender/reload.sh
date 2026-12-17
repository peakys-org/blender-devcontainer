# リポジトリのホットリロード
# Blender Extension のソースコードを直接置くローカルリポジトリ
REPOSITORY="${REPOSITORY:-/workspaces/development/repository/}"
REPO_ID="devcontainer"
# Blender の起動時に有効化する、ホットリロードを担う Extension (${REPOSITORY}hotload)
HOTLOAD_MODULE="bl_ext.${REPO_ID}.hotload"

init_repository(){
    mkdir -p "$REPOSITORY"
    local LIST
    LIST="$(blender/blender --command extension repo-list 2>/dev/null)" || true
    if ! grep -q "^${REPO_ID}:" <<< "$LIST"; then
        blender/blender --command extension repo-add --name "$REPO_ID" --directory "$REPOSITORY" --source USER "$REPO_ID"
    elif ! grep -A3 "^${REPO_ID}:" <<< "$LIST" | grep -q "directory: \"$(realpath -m "$REPOSITORY")/\?\""; then
        echo "warning: repository '${REPO_ID}' does not point to ${REPOSITORY}" >&2
    fi
}
start_hotreload(){
    init_repository
}
