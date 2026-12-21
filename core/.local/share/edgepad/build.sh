#!/usr/bin/env bash
# Build the same EdgePad on every architecture without changing a developer checkout.
set -euo pipefail

here=$(dirname "$(realpath -- "${BASH_SOURCE[0]}")")
bin="$here/../../bin/edgepad"
stamp="${XDG_STATE_HOME:-$HOME/.local/state}/edgepad/dotfiles-build"
revision=14cbe9313146628408d76c8d624096c3b12d3bed
patches=("$here/01-palm-geometry.patch" "$here/02-side-sliders.patch")

# Include the executable so replacing it with a stock build invalidates the stamp.
fingerprint() {
    {
        uname -m
        cat -- "$here/build.sh" "${patches[@]}" "$1"
    } | sha256sum
}

if [[ -x $bin && -f $stamp && $(<"$stamp") == "$(fingerprint "$bin")" ]]; then
    exit 0
fi
if [[ ${1:-} == --check ]]; then
    exit 1
fi

work=$(mktemp -d)
staged=
cleanup() {
    rm -rf -- "$work"
    if [[ -n $staged ]]; then
        rm -f -- "$staged"
    fi
}
trap cleanup EXIT

src="${EDGEPAD_SRC_DIR:-$HOME/Projects/edgepad}"
if ! git -C "$src" cat-file -e "$revision^{commit}" 2>/dev/null; then
    src="$work/upstream"
    git init --quiet "$src"
    git -C "$src" fetch --depth=1 --no-tags https://github.com/assembledev/edgepad.git "$revision"
fi
mkdir "$work/source"
git -C "$src" archive "$revision" | tar -xC "$work/source"
cd "$work/source"
for patch in "${patches[@]}"; do
    git apply --whitespace=error "$patch"
done

cargo build --release --locked --target-dir "$work/target"
cargo test --release --locked --target-dir "$work/target" --test side_sliders --test uinput_spec

# Rename on the target filesystem: the daemon can keep running the old inode.
mkdir -p -- "$(dirname "$bin")" "$(dirname "$stamp")"
staged=$(mktemp "$bin.XXXXXX")
install -m 0755 "$work/target/release/edgepad" "$staged"
signature=$(fingerprint "$staged")
mv -fT -- "$staged" "$bin"
staged=
printf '%s\n' "$signature" > "$stamp"
echo "Installed patched EdgePad. If already running, restart edgepad.service with the pad idle."
