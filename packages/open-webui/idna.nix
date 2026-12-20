{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  flit-core,
}:

buildPythonPackage (finalAttrs: {
  pname = "idna";
  version = "3.20";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "kjd";
    repo = "idna";
    tag = "v${finalAttrs.version}";
    hash = "sha256-RLwFtWOxsf0s1DI5sdwYY/DuXbhyADqAbp0arREIc30=";
  };

  build-system = [ flit-core ];

  pythonImportsCheck = [ "idna" ];

  # Upstream tests need test-only packages not present in the stable set.
  doCheck = false;

  meta = {
    description = "Internationalized Domain Names in Applications (IDNA)";
    homepage = "https://github.com/kjd/idna/";
    license = lib.licenses.bsd3;
  };
})
