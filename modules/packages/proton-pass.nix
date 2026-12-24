{ pkgs }:

# Track Proton's stable Linux package while nixpkgs catches up with releases.
let
  version = "1.46.0";
in
pkgs.proton-pass.overrideAttrs (_previous: {
  inherit version;
  src = pkgs.fetchurl {
    name = "proton-pass_${version}_amd64.deb";
    url = "https://proton.me/download/pass/linux/proton-pass_${version}_amd64.deb";
    hash = "sha256-CgLynfTt/X6Jw/yU/UL4I9m+giwBBTEnUBoadCGJJnU=";
  };
  # Proton Pass 1.46 renamed the Electron main bundle from index.js to
  # index.cjs. Keep the Nixpkgs resources-path patch working across both layouts.
  preInstall = ''
    asar extract usr/lib/proton-pass/resources/app.asar tmp
    rm usr/lib/proton-pass/resources/app.asar
    entrypoint=tmp/.webpack/main/index.js
    [[ -f "$entrypoint" ]] || entrypoint=tmp/.webpack/main/index.cjs
    substituteInPlace "$entrypoint" \
      --replace-fail "process.resourcesPath" "'$out/share/proton-pass'"
    asar pack tmp/ usr/lib/proton-pass/resources/app.asar
    rm -fr tmp
  '';
})
