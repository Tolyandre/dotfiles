{ ... }:
{
  # OpenEXR is only a test dependency of pillow-jxl-plugin. Its 26.11 build
  # requires newer Python build tools, so skip these tests until it is fixed.
  # https://github.com/NixOS/nixpkgs/issues/599382
  nixpkgs.overlays = [
    (_: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (_: python-prev: {
          pillow-jxl-plugin = python-prev.pillow-jxl-plugin.overridePythonAttrs {
            doCheck = false;
          };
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
