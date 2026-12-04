# Overlay: mise from upstream's release binary instead of nixpkgs' source build.
# Remove this file (and its line in flake.nix) once nixpkgs' mise is 2026.12.2 or later
# (https://github.com/NixOS/nixpkgs/pull/597104); evaluation warns when that happens.
#
# To move to a new release: set `version`, empty `hash`, build once to get the hash from the error, and set it.
final: prev:
let
  version = "2026.12.2";
in
{
  mise =
    prev.lib.warnIf (prev.lib.versionAtLeast prev.mise.version version)
      "nixpkgs' mise is ${prev.mise.version} now: remove the mise overlay (mise.nix)"
      (final.stdenvNoCC.mkDerivation {
        pname = "mise";
        inherit version;

        src = final.fetchurl {
          url = "https://github.com/jdx/mise/releases/download/v${version}/mise-v${version}-macos-arm64.tar.gz";
          hash = "sha256-sk1Y6hnc64XBmEfG6p/Il34hX38zsFA2iBcD+1CTcPk=";
        };

        nativeBuildInputs = [ final.installShellFiles ];

        # Why not the default fixup: it rewrites the binary, which breaks upstream's signature.
        dontFixup = true;

        # Why not the tarball's share/fish/vendor_conf.d: it activates mise in fish, which dotfiles already does.
        installPhase = ''
          runHook preInstall

          install -Dm755 bin/mise $out/bin/mise
          installManPage man/man1/mise.1
          gzip -9n $out/share/man/man1/mise.1

          export HOME=$TMPDIR MISE_OFFLINE=1
          for shell in bash fish zsh; do
            $out/bin/mise completion $shell > mise.$shell
          done
          installShellCompletion --bash mise.bash --fish mise.fish --zsh --name _mise mise.zsh

          mkdir -p $out/lib/mise
          touch $out/lib/mise/.disable-self-update

          runHook postInstall
        '';

        meta = {
          homepage = "https://mise.jdx.dev";
          description = "Front-end to your dev env";
          license = prev.lib.licenses.mit;
          mainProgram = "mise";
          sourceProvenance = [ prev.lib.sourceTypes.binaryNativeCode ];
          platforms = [ "aarch64-darwin" ];
        };
      });
}
