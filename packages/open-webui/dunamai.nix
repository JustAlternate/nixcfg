{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  poetry-core,
  packaging,
}:

buildPythonPackage (finalAttrs: {
  pname = "dunamai";
  version = "1.26.3";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "mtkennerly";
    repo = "dunamai";
    tag = "v${finalAttrs.version}";
    hash = "sha256-8R9ASAkn7cBWC1ZI4/k9b9rISpAEgyL9NJQDvQnbj+o=";
  };

  build-system = [ poetry-core ];

  dependencies = [ packaging ];

  pythonImportsCheck = [ "dunamai" ];

  # Upstream tests need test-only packages not present in the stable set.
  doCheck = false;

  meta = {
    description = "Dynamic version generation";
    mainProgram = "dunamai";
    homepage = "https://github.com/mtkennerly/dunamai";
    license = lib.licenses.mit;
  };
})
