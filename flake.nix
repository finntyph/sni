{
  description = "SNI - Super Nintendo Interface (gRPC API for SNES devices)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (_system: pkgs:
        let
          inherit (pkgs) stdenv;

          sni = pkgs.buildGoModule {
            pname = "sni";
            version = self.shortRev or self.dirtyShortRev or "unstable";

            src = lib.cleanSourceWith {
              src = self;
              filter = path: _type:
                !(lib.elem (baseNameOf path) [ "flake.nix" "flake.lock" ]);
            };

            vendorHash = "sha256-mDozXTIhD/ds7nArdzCb8yLubYYm5eb7Oa+HzDuuMFA=";

            subPackages = [ "cmd/sni" ];

            nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [
              pkgs.pkg-config
            ];

            buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
              pkgs.gtk3
              pkgs.libayatana-appindicator
            ];

            # udev rule for the FX Pak Pro / SD2SNES (Linux only)
            postInstall = lib.optionalString stdenv.hostPlatform.isLinux ''
              install -Dm644 linux/udev/rules.d/*.rules -t "$out/lib/udev/rules.d"
            '';

            meta = {
              description = "SNES Interface with gRPC API";
              homepage = "https://github.com/alttpo/sni";
              license = lib.licenses.mit;
              mainProgram = "sni";
              platforms = lib.platforms.linux ++ lib.platforms.darwin;
            };
          };
        in
        {
          inherit sni;
          default = sni;
        });

      devShells = forAllSystems (system: pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${system}.sni ];
          packages = [
            pkgs.gopls
            pkgs.grpcui
          ];
        };
      });
    };
}
