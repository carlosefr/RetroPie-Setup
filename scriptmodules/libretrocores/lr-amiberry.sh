#!/usr/bin/env bash

# This file is part of The RetroPie Project
#
# The RetroPie Project is the legal property of its developers, whose names are
# too numerous to list here. Please refer to the COPYRIGHT.md file distributed with this source.
#
# See the LICENSE.md file at the top-level directory of this distribution and
# at https://raw.githubusercontent.com/RetroPie/RetroPie-Setup/master/LICENSE.md
#

rp_module_id="lr-amiberry"
rp_module_desc="Amiberry Amiga emulator port for libretro"
rp_module_help="ROM Extensions: .adf .adz .chd .cue .dms .hdf .hdz .ipf .lha .m3u .uae .zip\n\nCopy your Amiga games to $romdir/amiga\n\nCopy the required BIOS files\nkick13.rom\nkick20.rom\nkick31.rom\nto $biosdir\n\nWHDLoad and the Kickstart RTB files are downloaded to $biosdir/amiberry/whdboot (delete WHDLoad and reinstall to update it)"
rp_module_licence="GPL3 https://raw.githubusercontent.com/BlitterStudio/amiberry/master/LICENSE"
rp_module_repo="git https://github.com/BlitterStudio/amiberry.git master"
rp_module_section="exp"
rp_module_flags="!all 64bit"

function depends_lr-amiberry() {
    getDepends zlib1g-dev nlohmann-json3-dev lhasa
}

function sources_lr-amiberry() {
    gitPullOrClone
    applyPatch "$md_data/01_whdboot_noload.diff"
}

function build_lr-amiberry() {
    make -C libretro clean
    # The core only looks for its data files (e.g. floppy sounds) in AMIBERRY_DATADIR, not in the system directory.
    make -C libretro NLOHMANN_JSON_INCLUDE=/usr/include AMIBERRY_DATADIR="$md_inst"
    md_ret_require="$md_build/libretro/amiberry_libretro.so"
}

function install_lr-amiberry() {
    md_ret_files=(
        'libretro/amiberry_libretro.so'
        'libretro/amiberry_libretro.info'
        'data'
        'whdboot'
        'README.md'
    )
}

function _whdload_lr-amiberry() {
    local dest="$biosdir/amiberry/whdboot"
    [[ -f "$dest/WHDLoad" ]] && return

    # Amiberry does not distribute WHDLoad. Fetch it from the source instead.
    local temp="$(mktemp -d)"
    download "https://www.whdload.de/whdload/WHDLoad_usr.lha" "$temp/WHDLoad_usr.lha"
    pushd "$temp"
    lhasa xq WHDLoad_usr.lha
    cp WHDLoad/C/WHDLoad "$dest/"
    popd
    rm -rf "$temp"
    chown "$__user":"$__group" "$dest/WHDLoad"
}

function _kickstart_rtb_lr-amiberry() {
    local dest="$biosdir/amiberry/whdboot/save-data/Kickstarts"
    [[ -f "$dest/kick40068.A1200.RTB" ]] && return

    # Amiberry does not distribute the Kickstart RTB files either. Fetch them from Aminet.
    local temp="$(mktemp -d)"
    download "https://aminet.net/util/boot/skick346.lha" "$temp/skick346.lha"
    if echo "02b4d01852d12ab391c6469064f917221a0f7319fd0b3ba6c359403ec1d59f96  $temp/skick346.lha" | sha256sum -c &>/dev/null; then
        pushd "$temp"
        lhasa xq skick346.lha
        cp -n Kickstarts/*.RTB "$dest/"
        popd
    else
        md_ret_errors+=("Failed to verify skick346.lha")
    fi
    rm -rf "$temp"
    chown -R "$__user":"$__group" "$dest"
}

function configure_lr-amiberry() {
    mkRomDir "amiga"
    defaultRAConfig "amiga"
    addEmulator 0 "$md_id" "amiga" "$md_inst/amiberry_libretro.so"
    addSystem "amiga"

    [[ "$md_mode" == "remove" ]] && return

    # Copy WHDBoot assets (matching the core version) to where the core looks for them.
    mkUserDir "$biosdir/amiberry"
    cp -R "$md_inst/whdboot" "$biosdir/amiberry/"
    chown -R "$__user":"$__group" "$biosdir/amiberry"

    _whdload_lr-amiberry
    _kickstart_rtb_lr-amiberry
}
