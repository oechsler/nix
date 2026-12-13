{ pkgs }:

# Spotify's stable Debian release moves ahead of the Snap build in nixpkgs.
let
  version = "1.3.4.258.gc60b10b0946a";
in
pkgs.spotify.overrideAttrs (previous: {
  inherit version;
  src = pkgs.fetchurl {
    name = "spotify-client-${version}_amd64.deb";
    url = "https://repository-origin.spotify.com/pool/non-free/s/spotify-client/spotify-client_${version}_amd64.deb";
    hash = "sha256-IPMnRB0RsgLILmW2nsmQ72MetmYF2hX0EHbASay3GOQ=";
  };
  nativeBuildInputs = previous.nativeBuildInputs ++ [ pkgs.dpkg ];
  unpackPhase = ''
    runHook preUnpack
    ${pkgs.dpkg}/bin/dpkg-deb --extract "$src" .
    runHook postUnpack
  '';
})
