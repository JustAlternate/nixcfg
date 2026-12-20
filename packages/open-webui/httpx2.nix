{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  hatchling,
  hatch-fancy-pypi-readme,
  uv-dynamic-versioning,
  anyio,
  certifi,
  httpcore2,
  idna,
}:

buildPythonPackage (finalAttrs: {
  pname = "httpx2";
  version = "2.13.1";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "pydantic";
    repo = "httpx2";
    tag = "v${finalAttrs.version}";
    hash = "sha256-XgjFiSwc4xCyPJcTB/Exh838fUOKsT0JRrha7s70C50=";
  };

  postPatch = ''
    pushd src/httpx2
  '';

  build-system = [
    hatchling
    hatch-fancy-pypi-readme
    uv-dynamic-versioning
  ];

  # The wrapper places idna 3.20 ahead of this version on PYTHONPATH.
  pythonRelaxDeps = [ "idna" ];

  dependencies = [
    anyio
    certifi
    httpcore2
    idna
  ];

  pythonImportsCheck = [ "httpx2" ];

  # Upstream tests need test-only packages not present in the stable set.
  doCheck = false;

  meta = {
    description = "A next generation HTTP client for Python";
    homepage = "https://github.com/pydantic/httpx2";
    license = lib.licenses.bsd3;
  };
})
