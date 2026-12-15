{
  description = "Nix-built Technitium DNS Server OCI image";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
        };

        entrypoint = pkgs.writeShellScriptBin "entrypoint.sh" ''
          set -euo pipefail

          DNS_CONFIG_DIR="''${DNS_CONFIG_DIR:-/config}"
          mkdir -p "$DNS_CONFIG_DIR"

          exec ${pkgs.technitium-dns-server}/bin/technitium-dns-server "$DNS_CONFIG_DIR" "$@"
        '';

        image = pkgs.dockerTools.buildLayeredImage {
          name = "technitium-dns";
          tag = "latest";
          maxLayers = 16;

          contents = [
            pkgs.cacert
            pkgs.coreutils
            pkgs.bash
            pkgs.iana-etc
            pkgs.openssl
            pkgs.technitium-dns-server
            entrypoint
          ];

          config = {
            Labels = {
              "org.opencontainers.image.title" = "Technitium DNS";
              "org.opencontainers.image.description" = "Nix-built Technitium DNS Server OCI image";
              "org.opencontainers.image.source" = "https://github.com/RogerNavelsaker/technitium-dns";
              "org.opencontainers.image.vendor" = "Roger Navelsaker";
              "org.opencontainers.image.revision" = if self ? dirtyRev then self.dirtyRev else self.rev or "unknown";
            };
            Entrypoint = [ "${entrypoint}/bin/entrypoint.sh" ];
            Env = [
              "PATH=${pkgs.lib.makeBinPath [ pkgs.coreutils pkgs.bash pkgs.openssl pkgs.technitium-dns-server ]}"
              "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
              "SSL_CERT_DIR=${pkgs.cacert}/etc/ssl/certs"
              "OPENSSL_CONF=${pkgs.openssl.out}/etc/ssl/openssl.cnf"
              "DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1"
              "HOME=/config"
              "DNS_CONFIG_DIR=/config"
            ];
            WorkingDir = "/config";
            Volumes = {
              "/config" = {};
            };
            ExposedPorts = {
              "53/tcp" = {};
              "53/udp" = {};
              "443/tcp" = {};
              "853/tcp" = {};
              "853/udp" = {};
              "5380/tcp" = {};
              "53443/tcp" = {};
            };
          };

          extraCommands = ''
            mkdir -p config tmp etc/ssl/certs
            chmod 1777 tmp
            ln -s ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt etc/ssl/certs/ca-certificates.crt
            echo "hosts: files dns" > etc/nsswitch.conf
            echo "root:x:0:0:root:/config:/bin/sh" > etc/passwd
          '';
        };
      in
      {
        packages = {
          inherit image entrypoint;
          default = image;
        };
      });
}
