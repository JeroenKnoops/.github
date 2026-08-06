{
  inputs.nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz";

  outputs =
    { nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;
      forAllSystems = lib.genAttrs lib.systems.doubles.linux;
      pkgsFor = system: nixpkgs.legacyPackages.${system} or (import nixpkgs { inherit system; });
    in
    {
      checks = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          python = pkgs.python3.withPackages (pythonPackages: [ pythonPackages.matplotlib ]);
        in
        {
          python =
            pkgs.runCommand "python-checks"
              {
                nativeBuildInputs = [
                  pkgs.ruff
                  pkgs.ty
                ];
              }
              ''
                cd ${./.}
                ruff check --no-cache \
                  scripts/generate_org_activity.py \
                  scripts/render_org_activity.py
                ty check --python ${python}/bin/python \
                  scripts/generate_org_activity.py \
                  scripts/render_org_activity.py
                touch $out
              '';
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          python = pkgs.python3.withPackages (pythonPackages: [ pythonPackages.matplotlib ]);
        in
        {
          default = pkgs.mkShell {
            strictDeps = true;
            packages = [
              python
              pkgs.ruff
              pkgs.ty
            ];
          };
        }
      );
    };
}
