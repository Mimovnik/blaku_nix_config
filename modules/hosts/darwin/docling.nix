# Fixes needed to build docling (PDF/DOCX/… → Markdown for LLMs) on darwin:
#
# 1. nixpkgs' docling-parse (5.0.0) is both out of the range docling requires
#    (>=4.7.0,<5.0.0) and marked broken — its C++ extension fails to compile
#    against nlohmann_json 3.12. Install it from the prebuilt PyPI wheel instead.
#    https://github.com/docling-project/docling-parse/issues/172
#    Wheel is cp313 / macOS arm64 — matches the only host (airM4, aarch64-darwin).
#    Keep the version inside the range docling requires; to bump, change
#    `version` below and rebuild — nix prints the corrected hash. When nixpkgs
#    ships an in-range, unbroken docling-parse, delete this file.
#
# 2. accelerate's test suite crashes (SIGTRAP) on darwin in its FSDP/distributed
#    tests, which docling never exercises. Skip the check phase. docling's own
#    test suite also fails in the sandbox (groundtruth drift across versions +
#    rapidocr trying to write models into the read-only store) — skip it too.
#
# 3. docling pins typer <0.17 and huggingface-hub <1, but nixpkgs ships 0.19 and
#    1.10.2. Relax both bounds. docling also lists ocrmac (Apple Vision OCR) as a
#    darwin dependency, but it isn't in nixpkgs (needs pyobjc-framework-Vision,
#    also unpackaged) — drop it; docling's other OCR backends still work. And
#    polyfactory, a new runtime dep, isn't wired into nixpkgs' docling — add it.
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
                doCheck = false;
                pythonRelaxDeps = true;
                pythonRemoveDeps = (old.pythonRemoveDeps or []) ++ ["ocrmac"];
                dependencies = (old.dependencies or []) ++ [pyfinal.polyfactory];
              });

              docling-parse = pyfinal.buildPythonPackage rec {
                pname = "docling-parse";
                version = "4.7.3";
                format = "wheel";

                src = pyfinal.fetchPypi {
                  pname = "docling_parse";
                  inherit version format;
                  dist = "cp313";
                  python = "cp313";
                  abi = "cp313";
                  platform = "macosx_14_0_arm64";
                  hash = "sha256-bLT+jGLeBrcOazjEvWCPQeo+nXFUpOBfmjxNiUT+OiU=";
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
