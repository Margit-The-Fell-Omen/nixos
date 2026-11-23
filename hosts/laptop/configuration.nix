{
    config,
    lib,
    pkgs,
    ...
}: {
    config = {
        environment.systemPackages = [
            pkgs.cmake
            pkgs.llvmPackages_20.systemLibcxxClang
            pkgs.qtcreator
            pkgs.steam
            pkgs.opencode
            pkgs.obsidian
            pkgs.jetbrains.idea
            pkgs.qbittorrent
            pkgs.tree
            pkgs.brightnessctl
            pkgs.libreoffice
        ];

        virtualisation.docker.enable = true;
        networking.firewall.trustedInterfaces = ["docker0" "br-+"];
        virtualisation.docker.daemon.settings.icc = true;
        virtualisation.libvirtd.qemu.swtpm.enable = true;
        users.users.ushki.extraGroups = ["docker"];

        programs.steam = {
            enable = true;
            remotePlay.openFirewall = true;
            dedicatedServer.openFirewall = true;
        };

        hardware.nvidia-container-toolkit.enable = lib.mkForce false;

        hostSettings = {
            users = [
                {
                    name = "ushki";
                    isAdmin = true;
                }
            ];

            virtualization.libvirt.enable = true;

            hardware = {
                graphics = {
                    nvidia.enable = false;
                    amd.enable = true;
                };

                laptop.enable = false;

                bluetooth.enable = true;
            };

            audio.enable = true;

            mullvad.enable = true;

            desktop.hyprland.enable = true;

            sddm.enable = true;

            styling = {
                enable = true;

                theme = "signalis";

                fonts = {
                    serif = {
                        name = "Fira Sans";
                        package = pkgs.fira-sans;
                    };
                };

                plymouth.enable = true;

                grub.theme = "cybergrub-2077";
            };
        };

        # IMPORTANT: set to the value in `/etc/nixos/configuration.nix` and NEVER change it again
        # for explanation, see the comments in the aforementioned file
        system.stateVersion = "25.05";
    };
}
