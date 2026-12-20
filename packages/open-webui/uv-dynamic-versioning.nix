{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  hatchling,
  dunamai,
  jinja2,
  tomlkit,
}:

buildPythonPackage rec {
  pname = "uv-dynamic-versioning";
  version = "0.14.1";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "ninoseki";
    repo = "uv-dynamic-versioning";
    tag = "v${version}";
    leaveDotGit = true;
    hash = "sha256-AezI7CL+YJik1WfLecvVI1w5fmAPAaoc0TWTwBWMfPg=";
  };

  build-system = [ hatchling ];

  dependencies = [
    dunamai
    hatchling
    jinja2
    tomlkit
  ];

  pythonImportsCheck = [ "uv_dynamic_versioning" ];

  setupHook = ./uv-dynamic-versioning-setup-hook.sh;

  # Upstream tests need test-only packages not present in the stable set.
  doCheck = false;

  meta = {
    description = "Dynamic versioning based on VCS tags for uv/hatch project";
    homepage = "https://github.com/ninoseki/uv-dynamic-versioning";
    license = lib.licenses.mit;
  };
}
