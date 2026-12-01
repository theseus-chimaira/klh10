#!/bin/sh
# Build the host component and install into the selected PDP-10 prefix.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
: "${PDP10_PREFIX:?set PDP10_PREFIX}"
case "$PDP10_PREFIX" in /*) ;; *) PDP10_PREFIX="$PWD/$PDP10_PREFIX" ;; esac
export PDP10_PREFIX
: "${TMPDIR:=$HOME/tmp}"
export TMPDIR
mkdir -p "$TMPDIR"
. "$root/install-priv-v1.sh"
: "${JOBS:=2}"
case "$JOBS" in ''|*[!0-9]*|0) echo "invalid JOBS" >&2; exit 2;; esac

# Build all existing interactive configurations. The KL10 remains
# excluded from the compiler execution matrix, not from installation.
work=$(mktemp -d "$TMPDIR/klh10-host-build-v1.XXXXXXXX")
printf 'Build directory: %s\n' "$work"
cd "$work"
"$root/configure" --prefix="$PDP10_PREFIX" --with-vde=no --disable-bridge
for model in kl ks ks-its; do
    make -C "bld-$model" -j"$JOBS" all
done
# Install the union; upstream install rotates old executables per model.
for model in kl ks ks-its; do
    p10_install_bin "bld-$model/kn10-$model" "kn10-$model"
done
for name in dprpxx dptm03 dpni20 dpimp dpchaos enaddr tapedd udlconv uexbconv vdkfmt wfconv wxtest; do
    for model in kl ks ks-its; do
        if [ -x "bld-$model/$name" ]; then
            p10_install_bin "bld-$model/$name" "$name"
            break
        fi
    done
done
