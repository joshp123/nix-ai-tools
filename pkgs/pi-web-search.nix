{ lib, callPackage, pi-coding-agent }:

((callPackage ./pi-package.nix {
  inherit pi-coding-agent;
}) rec {
  pname = "pi-web-search";
  version = "2.0.0";
  url = "https://registry.npmjs.org/pi-web-search/-/pi-web-search-${version}.tgz";
  hash = "sha256-X477p4LnoVpM9wc5bCB4I+w6LaGABJyDXeDdh0r1nbo=";

  meta = with lib; {
    description = "Provider-native web search and URL context extension for Pi";
    homepage = "https://github.com/ttttmr/pi-web-search";
    license = licenses.mit;
    platforms = platforms.unix;
  };
})
