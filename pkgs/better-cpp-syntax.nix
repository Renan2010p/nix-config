{ lib, vscode-utils }:

vscode-utils.buildVscodeMarketplaceExtension {
  mktplcRef = {
    name = "better-cpp-syntax";
    publisher = "jeff-hykin";
    version = "1.27.1";
    hash = "sha256-GO/ooq50KLFsiEuimqTbD/mauQYcD/p2keHYo/6L9gw=";
  };

  meta = {
    description = "Better C++ syntax highlighting for VS Code / VSCodium";
    homepage = "https://github.com/jeff-hykin/better-cpp-syntax";
    downloadPage = "https://marketplace.visualstudio.com/items?itemName=jeff-hykin.better-cpp-syntax";
    license = lib.licenses.mit;
  };
}
