{ lib, stdenvNoCC, fetchurl, jq, pi-coding-agent }:

stdenvNoCC.mkDerivation rec {
  pname = "pi-web-search";
  version = "2.0.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/pi-web-search/-/pi-web-search-${version}.tgz";
    hash = "sha256-X477p4LnoVpM9wc5bCB4I+w6LaGABJyDXeDdh0r1nbo=";
  };

  # Pi provides the peer dependencies at run time. The package lives outside
  # Pi's own node_modules tree, so link them in.
  installPhase = ''
    runHook preInstall

    package="$out/share/pi/packages/pi-web-search"
    mkdir -p "$package/node_modules"
    cp -R . "$package"
    ln -s ${pi-coding-agent}/lib/node_modules/@earendil-works/pi-coding-agent/node_modules/{@earendil-works,typebox} \
      "$package/node_modules/"

    runHook postInstall
  '';

  # Load the extension the way Pi does at startup, so that a version that needs
  # something new is never published. RPC mode loads extensions, needs no model
  # or key, and exits when stdin closes; a load failure exits non-zero. It can't
  # show a dependency that is imported later, or a declared extension file that
  # is missing, so check for those first.
  doInstallCheck = true;
  nativeInstallCheckInputs = [ jq ];
  installCheckPhase = ''
    runHook preInstallCheck

    package="$out/share/pi/packages/pi-web-search"
    jq -e '(.dependencies // {}) == {}' "$package/package.json"
    (cd "$package" && jq -er '.pi.extensions[]' package.json | xargs ls)
    HOME="$TMPDIR" ${pi-coding-agent}/bin/pi --offline --no-session \
      --no-extensions --no-skills --no-prompt-templates --no-themes --no-context-files \
      --extension "$package" --mode rpc </dev/null

    runHook postInstallCheck
  '';

  meta = with lib; {
    description = "Provider-native web search and URL context extension for Pi";
    homepage = "https://github.com/ttttmr/pi-web-search";
    license = licenses.mit;
    platforms = platforms.unix;
  };
}
