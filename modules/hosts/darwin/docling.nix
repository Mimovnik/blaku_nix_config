# Fixes needed to build docling (PDF/DOCX/… → Markdown for LLMs) on darwin:
#
# 1. docling-parse is marked broken in nixpkgs — its C++ extension fails to
#    compile against nlohmann_json 3.12. Install it from the prebuilt PyPI
#    wheel instead. https://github.com/docling-project/docling-parse/issues/172
#    Wheel is cp313 / macOS arm64 — matches the only host (airM4, aarch64-darwin).
#    Keep the version inside the range nixpkgs' docling requires (currently
#    >=4.2.2,<5.0.0); to bump, change `version` below and rebuild — nix prints
#    the corrected hash. When nixpkgs unbreaks docling-parse, delete this file.
#
# 2. accelerate's test suite crashes (SIGTRAP) on darwin in its FSDP/distributed
#    tests, which docling never exercises. Skip the check phase.
#
# 3. docling pins typer <0.17, but nixpkgs ships 0.19. Relax the bound.
#
# 4. PyTorch's MPS (Apple GPU) backend crashes with SIGTRAP during inference;
#    the docling CLI is wrapped to force `--device cpu`. The wrapper also
#    defaults `--image-export-mode referenced` so figures are saved as separate
#    files instead of base64-inlined, keeping the Markdown usable by LLMs.
{
  flake.modules.darwin.base = {
    nixpkgs.overlays = [
      (final: prev: {
        # Bake CPU device + file-based image export into the docling CLI.
        # Both stay overridable on the command line (last value wins).
        docling = final.symlinkJoin {
          name = "docling-${final.python3Packages.docling.version}";
          paths = [final.python3Packages.docling];
          nativeBuildInputs = [final.makeWrapper];
          postBuild = ''
            wrapProgram $out/bin/docling \
              --add-flags "--device cpu --image-export-mode referenced"
          '';
        };

        pythonPackagesExtensions =
          prev.pythonPackagesExtensions
          ++ [
            (pyfinal: pyprev: {
              accelerate = pyprev.accelerate.overridePythonAttrs (_: {
                doCheck = false;
              });

              docling = pyprev.docling.overridePythonAttrs (old: {
                pythonRelaxDeps = (old.pythonRelaxDeps or []) ++ ["typer"];
              });

              docling-parse = pyfinal.buildPythonPackage rec {
                pname = "docling-parse";
                version = "4.5.0";
                format = "wheel";

                src = pyfinal.fetchPypi {
                  pname = "docling_parse";
                  inherit version format;
                  dist = "cp313";
                  python = "cp313";
                  abi = "cp313";
                  platform = "macosx_14_0_arm64";
                  hash = "sha256-No69si7AOqKbJdJoTlHHT24WeraAnNe7W7W5fP4hv4w=";
                };

                dependencies = with pyfinal; [
                  tabulate
                  pillow
                  pydantic
                  docling-core
                ];

                pythonRelaxDeps = ["pydantic" "pillow"];
                pythonImportsCheck = ["docling_parse"];

                meta = pyprev.docling-parse.meta // {broken = false;};
              };
            })
          ];
      })
    ];
  };
}
