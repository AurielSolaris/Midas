#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
app_id=io.github.aurielsolaris.Midas
runtime_version=26.08
arch=$(flatpak --default-arch)
output_dir=$PWD/build/flatpak
mkdir -p "$output_dir"
work_dir=$(mktemp -d "$output_dir/work.XXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

./gradlew :midasApp-desktop:createDistributable "$@"

build_dir=$work_dir/app
flatpak build-init "$build_dir" "$app_id" org.freedesktop.Sdk org.freedesktop.Platform "$runtime_version"
files=$build_dir/files

mkdir -p "$files/opt/midas"
cp -a midasApp-desktop/build/compose/binaries/main/app/Midas/. "$files/opt/midas/"
install -Dm755 flatpak/midas "$files/bin/midas"
install -Dm644 "flatpak/$app_id.desktop" "$files/share/applications/$app_id.desktop"
install -Dm644 "flatpak/$app_id.metainfo.xml" "$files/share/metainfo/$app_id.metainfo.xml"
install -Dm644 midasApp-desktop/icons/icon.png "$files/share/icons/hicolor/256x256/apps/$app_id.png"
install -Dm644 midasApp-desktop/icons/icon-512.png "$files/share/icons/hicolor/512x512/apps/$app_id.png"
install -Dm644 LICENSE "$files/share/licenses/$app_id/LICENSE"

flatpak build-finish --command=midas \
    --share=ipc --socket=x11 --socket=pulseaudio --device=dri --share=network \
    --filesystem=xdg-videos:ro --filesystem=xdg-download:ro \
    --filesystem=xdg-videos/Midas:create --filesystem=xdg-pictures/Midas:create \
    "$build_dir"
flatpak build-export "$work_dir/repo" "$build_dir" stable
bundle=$app_id-$arch.flatpak
flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo \
    "$work_dir/repo" "$work_dir/$bundle" "$app_id" stable
mv -f -- "$work_dir/$bundle" "$output_dir/$bundle"
printf 'Flatpak bundle: %s\n' "$output_dir/$bundle"
