{
    config,
    lib,
    options,
    pkgs,
    ...
}: let
    cfg = config.hostSettings.mullvad;

    # nixpkgs split Mullvad into `pkgs.mullvad` (daemon) and
    # `pkgs.mullvad-vpn` (GUI) and added `services.mullvad-vpn.gui.enable`.
    # Keep this module working on both the old and the new package layout.
    newMullvadLayout = options ? services.mullvad-vpn.gui.enable;
in {
    options = {
        hostSettings = {
            mullvad.enable = lib.mkEnableOption "Mullvad VPN";
        };
    };

    config = lib.mkIf cfg.enable (lib.mkMerge [
        {
            services.mullvad-vpn.enable = true;
        }

        (lib.mkIf newMullvadLayout {
            # The daemon is `pkgs.mullvad` (the module default); this installs
            # the GUI separately.  Do not set `package = pkgs.mullvad-vpn`,
            # that is the GUI-only package in the new layout.
            services.mullvad-vpn.gui.enable = true;
        })

        (lib.mkIf (!newMullvadLayout) {
            # Old layout: `mullvad-vpn` still contains the daemon and the GUI.
            services.mullvad-vpn.package = pkgs.mullvad-vpn;
        })

        # Do not enable early boot blocking.  If mullvad-daemon fails to start
        # (for example because D-Bus is unavailable), the firewall stays in
        # "block all traffic" mode and the machine has no network at all.
        # enableEarlyBootBlocking = true;
    ]);
}
