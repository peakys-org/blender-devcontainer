# リポジトリのホットリロード
EXTENSIONS="${EXTENSIONS:-/workspaces/development/extensions/}"
REPOSITORY="${REPOSITORY:-/workspaces/development/repository/}"
# 拡張機能をインストールするローカルリポジトリ
REPO_ID="devcontainer"

update_extension(){
    local EXTENSION="$1"
    local MANIFEST="$EXTENSION/blender_manifest.toml"
    local PACKAGE
    # パッケージ名はマニフェストの id から取得する
    PACKAGE="$(python -c 'import sys, tomllib; print(tomllib.load(open(sys.argv[1], "rb"))["id"])' "$MANIFEST")" || return 1
    local ZIP="${REPOSITORY}${PACKAGE}.zip"
    if blender/blender --command extension validate "$EXTENSION"; then
        blender/blender --command extension build --source-dir "$EXTENSION" --output-filepath "$ZIP"
        blender/blender --command extension remove "${REPO_ID}.${PACKAGE}" || true
        blender/blender --command extension install-file --repo "$REPO_ID" --enable "$ZIP"
    fi
}
update_all_extensions(){
    for EXTENSION in "$EXTENSIONS"*; do
        if [ -d "$EXTENSION" ]; then
            local MANIFEST="$EXTENSION/blender_manifest.toml"
            if [ -f "$MANIFEST" ]; then
                update_extension "$EXTENSION"
            fi
        fi
    done
}
init_repository(){
    if [ ! -d "$EXTENSIONS" ]; then
        mkdir -p "$EXTENSIONS"
        chown -R "${DOCKER_USER}:${DOCKER_USER}" "$EXTENSIONS"
        chmod -R 0755 "$EXTENSIONS"
    fi
    if [ ! -d "$REPOSITORY" ]; then
        mkdir -p "$REPOSITORY"
        chown -R "${DOCKER_USER}:${DOCKER_USER}" "$REPOSITORY"
        chmod -R 0755 "$REPOSITORY"
    fi
    if ! blender/blender --command extension repo-list 2>/dev/null | grep -q "^${REPO_ID}:"; then
        blender/blender --command extension repo-add --name "$REPO_ID" --source USER "$REPO_ID"
    fi
    update_all_extensions
}
watch(){
    inotifywait -m -r -e moved_to -e close_write -e delete --format '%w%f %e' "$EXTENSIONS" |
    while read -r path event; do
        update_all_extensions &
    done
}
start_hotreload(){
    init_repository
    watch &
    watch_pid=$!
}
