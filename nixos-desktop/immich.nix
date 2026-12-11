{ unstable, ... }:
{
  # nixos-26.11's OpenEXR 3.5.4 requires Python build tools newer than the
  # versions in that package set. Build the compatible 3.5.2 source from the
  # existing unstable input until the stable package is fixed.
  # https://github.com/NixOS/nixpkgs/issues/599382
  nixpkgs.overlays = [
    (_: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (_: python-prev: {
          openexr = python-prev.openexr.overridePythonAttrs (old: {
            inherit (unstable.python3Packages.openexr) version src;
            postPatch = old.postPatch + ''
              substituteInPlace pyproject.toml \
                --replace-fail "cmake.targets" "build.targets"
            '';
          });
        })
      ];
    })
  ];

  services.immich = {
    enable = true;
    mediaLocation = "/mnt/data/immich";
    # settings = {
    #   server.externalDomain = "https://immich.toly.is-cool.dev";
    # };

    machine-learning = {
      environment = {
        HSA_OVERRIDE_GFX_VERSION = "10.3.0";
        HSA_USE_SVM = "0";
      };
    };

    # `null` will give access to all devices
    accelerationDevices = null;
  };
}
