{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  python3Packages,
  fetchurl,
  aws-lc,
  pkg-config,
  rustPlatform,
  zstdLib,
  aiohttpLib,
}:
let
  pname = "open-webui";
  version = "0.14.3";

  src = fetchFromGitHub {
    owner = "open-webui";
    repo = "open-webui";
    tag = "v${version}";
    hash = "sha256-GQe3ETy15YefcNu089zRIjszoBKFA+9jK5j6guLluqg=";
  };

  # Put idna 3.20 and aiohttp 3.14.5 ahead of the stable set's older versions
  # at runtime without rebuilding every consumer. httpx2 2.13.1 uses
  # idna.decode(..., display=True), and Open WebUI imports aiohttp's
  # encode_basic_auth.
  idna20 = python3Packages.callPackage ./idna.nix { };

  # Build Monty with the isolated Rust/native dependency set while keeping
  # Open WebUI's Python runtime from the host's cached Python 3.13 packages.
  python3Packages' = python3Packages.overrideScope (
    final: _prev: {
      # Open WebUI 0.14.3 needs mcp 2.3.0, httpx2 >= 2.10.0,
      # uv-dynamic-versioning >= 0.14.1, and dunamai ~=1.26.1; the stable
      # Python 3.13 set has older versions of all four.
      dunamai = final.callPackage ./dunamai.nix { };
      uv-dynamic-versioning = final.callPackage ./uv-dynamic-versioning.nix { };
      httpcore2 = final.callPackage ./httpcore2.nix { };
      httpx2 = final.callPackage ./httpx2.nix { };
      mcp-types = final.callPackage ./mcp-types.nix { };
      mcp = final.callPackage ./mcp.nix { };
      pydantic-monty-runtime = final.callPackage ./monty-runtime.nix {
        inherit pkg-config rustPlatform;
        zstd = zstdLib;
      };
      pydantic-monty-client = final.callPackage ./monty-client.nix {
        inherit aws-lc pkg-config rustPlatform;
      };
      pydantic-monty_1 = final.callPackage ./monty.nix { };
      pydantic-monty = final.pydantic-monty_1;
    }
  );

  # we need datasets_3 for SpeechT5 embeddings
  datasets = python3Packages'.datasets_3;

  frontend = buildNpmPackage rec {
    pname = "open-webui-frontend";
    inherit version src;

    # the backend for run-on-client-browser python execution
    # must match the version that is locked in package-lock.json
    pyodideVersion = "314.0.3";
    pyodide = fetchurl {
      hash = "sha256-oCgELZDbqedP377PNuqn1X6IvwrWGNnFBZ6xBAqnYSo=";
      url = "https://github.com/pyodide/pyodide/releases/download/${pyodideVersion}/pyodide-${pyodideVersion}.tar.bz2";
    };

    npmDepsHash = "sha256-DWLDQTBPL2ndsWDJP25hYieG1Y1DkQCvJU1T83aF4K8=";

    npmFlags = [ "--force" ];

    # Disabling `pyodide:fetch` as it downloads packages during `buildPhase`
    # Until this is solved, running python packages from the browser will not work.
    postPatch = ''
      substituteInPlace package.json \
        --replace-fail "npm run pyodide:fetch && " "" \
        --replace-fail "--max-old-space-size=12288" "--max-old-space-size=8192"
    '';

    env = {
      CYPRESS_INSTALL_BINARY = "0"; # disallow cypress from downloading binaries in sandbox
      ONNXRUNTIME_NODE_INSTALL_CUDA = "skip";
    };

    preBuild = ''
      tar xf ${pyodide} -C static/
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out/share
      cp -a build $out/share/open-webui

      runHook postInstall
    '';
  };
in
python3Packages'.buildPythonApplication (finalAttrs: {
  inherit pname version src;
  pyproject = true;

  build-system = with python3Packages'; [ hatchling ];

  # Not force-including the frontend build directory as frontend is managed by the `frontend` derivation above.
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail ', build = "open_webui/frontend"' ""
  '';

  env.HATCH_BUILD_NO_HOOKS = true;

  pythonRelaxDeps = true;

  dependencies =
    with python3Packages';
    [
      accelerate
      aiocache
      aiodns
      aiofiles
      aiohttp
      aiosqlite
      alembic
      anthropic
      apscheduler
      argon2-cffi
      asgiref
      async-timeout
      asyncssh
      authlib
      av
      azure-ai-documentintelligence
      azure-identity
      azure-storage-blob
      bcrypt
      beautifulsoup4
      black
      boto3
      brotli
      brotlicffi
      chardet
      chromadb
      cryptography
      datasets
      ddgs
      docx2txt
      einops
      fake-useragent
      fastapi
      faster-whisper
      fpdf2
      ftfy
      google-api-python-client
      google-auth-httplib2
      google-auth-oauthlib
      google-cloud-storage
      google-genai
      google-re2
      googleapis-common-protos
      hiredis
      httpx
      httpx2
      icalendar
      itsdangerous
      jiter
      joserfc
      langchain
      langchain-classic
      langchain-community
      langchain-text-splitters
      ldap3
      loguru
      lxml
      markdown
      mcp
      msoffcrypto-tool
      nltk
      olefile
      onnxruntime
      openai
      opencv-python-headless
      openpyxl
      opensearch-py
      opentelemetry-api
      opentelemetry-exporter-otlp
      opentelemetry-instrumentation
      opentelemetry-instrumentation-aiohttp-client
      opentelemetry-instrumentation-fastapi
      opentelemetry-instrumentation-httpx
      opentelemetry-instrumentation-logging
      opentelemetry-instrumentation-redis
      opentelemetry-instrumentation-requests
      opentelemetry-instrumentation-sqlalchemy
      opentelemetry-instrumentation-system-metrics
      opentelemetry-sdk
      orjson
      pandas
      pillow
      psutil
      psycopg
      pyarrow
      pycrdt
      pydantic
      pydantic-monty
      pydub
      pyjwt
      pymdown-extensions
      pymysql
      pyotp
      pypandoc
      pypdf
      python-calamine
      python-docx
      python-dotenv
      python-mimeparse
      python-multipart
      python-pptx
      python-socketio
      python3-saml
      pytube
      pytz
      pyxlsb
      qrcode
      rank-bm25
      rapidocr
      redis
      regex
      requests
      restrictedpython
      sentence-transformers
      sentencepiece
      snowballstemmer
      soundfile
      sqlalchemy
      starlette-compress
      starsessions
      tiktoken
      transformers
      uvicorn
      validators
      xlrd
      youtube-transcript-api
    ]
    ++ (with httpx.optional-dependencies; brotli ++ cli ++ http2 ++ socks ++ zstd)
    ++ uvicorn.optional-dependencies.standard
    ++ psycopg.optional-dependencies.c
    ++ pyjwt.optional-dependencies.crypto
    ++ sqlalchemy.optional-dependencies.asyncio
    ++ starsessions.optional-dependencies.redis;

  optional-dependencies = with python3Packages'; {
    postgres = [
      pgvector
      psycopg2-binary
    ];

    mariadb = [
      mariadb
    ];

    all = [
      azure-search-documents
      elasticsearch
      oracledb
      pinecone
      playwright
      pymilvus
      pymongo
      qdrant-client
      weaviate-client
    ]
    ++ finalAttrs.passthru.optional-dependencies.mariadb
    ++ finalAttrs.passthru.optional-dependencies.postgres;
  };

  pythonImportsCheck = [
    "open_webui"
    "asyncssh"
    "av"
    "icalendar"
    "jiter"
    "olefile"
    "pydantic_monty"
    "python_calamine"
    "onelogin.saml2"
    "snowballstemmer"
  ];

  makeWrapperArgs = [
    "--set"
    "FRONTEND_BUILD_DIR"
    "${frontend}/share/open-webui"
    "--set"
    "MONTY_BIN"
    "${python3Packages'.pydantic-monty-runtime}/bin/monty"
    "--prefix"
    "PYTHONPATH"
    ":"
    "${idna20}/${python3Packages.python.sitePackages}:${aiohttpLib}/${python3Packages.python.sitePackages}"
  ];

  passthru = {
    updateScript = ./update.sh;
    inherit frontend;
  };

  meta = {
    changelog = "https://github.com/open-webui/open-webui/blob/${src.tag}/CHANGELOG.md";
    description = "Comprehensive suite for LLMs with a user-friendly WebUI";
    homepage = "https://github.com/open-webui/open-webui";
    # License history is complex: originally MIT, then a potentially problematic
    # relicensing to a modified BSD-3 clause occurred around v0.5.5/v0.6.6.
    # Due to these concerns and non-standard terms, it's treated as custom non-free.
    license = lib.licenses.mkLicense {
      shortName = "openWebUI";
      fullName = "Open WebUI License";
      url = "https://github.com/open-webui/open-webui/blob/0cef844168e97b70de2abee4c076cc30ffec6193/LICENSE";
      # Marked non-free due to concerns over the MIT -> modified BSD-3 relicensing process,
      # potentially unclear/contradictory statements, and non-standard branding requirements.
      free = false;
    };
    longDescription = ''
      User-friendly WebUI for LLMs. Note on licensing: Code in Open WebUI prior
      to version 0.5.5 was MIT licensed. Since version 0.6.6, the project has
      adopted a modified BSD-3-Clause license that includes branding requirements
      and whose relicensing process from MIT has raised concerns within the community.
      Nixpkgs treats this custom license as non-free due to these factors.
    '';
    mainProgram = "open-webui";
    maintainers = with lib.maintainers; [
      shivaraj-bh
      codgician
    ];
  };
})
