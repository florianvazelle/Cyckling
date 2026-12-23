{
  description = "Cyckling: the Linux package, and a dev shell for Godot Android exports";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    godot-overlay = {
      url = "github:florianvazelle/godot-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
  };

  outputs = {
    nixpkgs,
    flake-utils,
    godot-overlay,
    ...
  }: let
    # The Linux preset and the NativeBle library target x86_64 only.
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    cyckling = pkgs.callPackage ./packaging/nix/package.nix {
      inherit (godot-overlay.packages.${system}."4_7_2_stable") mkGodot;
    };
  in
    {
      packages.${system}.default = cyckling;
      apps.${system}.default = flake-utils.lib.mkApp {drv = cyckling;};
    }
    // flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        config.android_sdk.accept_license = true;
      };

      # Matches Godot 4.7's Android template (android/build/config.gradle) and tools/android-sdk.nix.
      buildTools = "36.1.0";
      android_sdk =
        (pkgs.androidenv.composeAndroidPackages {
          platformVersions = ["36"];
          buildToolsVersions = [buildTools];
          includeNDK = false;
          includeEmulator = false;
          includeSystemImages = false;
        })
        .androidsdk;
      sdk = "${android_sdk}/libexec/android-sdk";
    in {
      devShells.default = pkgs.mkShell {
        packages = [android_sdk pkgs.jdk17 pkgs.just pkgs.cargo pkgs.rustc];  # Rust: native/ble and native/ridepack

        # No ANDROID_SDK_ROOT: Gradle fails when it differs from the ANDROID_HOME that Godot sets.
        ANDROID_HOME = sdk;
        JAVA_HOME = pkgs.jdk17.home;
        # NixOS can't run the aapt2 Gradle downloads; use the SDK's patched one.
        GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${sdk}/build-tools/${buildTools}/aapt2";

        # Godot reads the SDK and JDK paths only from its editor settings, so give them stable paths to point at.
        shellHook = ''
          mkdir -p build
          ln -sfn ${sdk} build/android-sdk-flake
          ln -sfn ${pkgs.jdk17.home} build/jdk-flake
        '';
      };
    });
}
