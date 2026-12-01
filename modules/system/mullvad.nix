{
    config,
    lib,
    ...
}: {
    options = {
        hostSettings = {
            mullvad.enable = lib.mkEnableOption "Mullvad VPN";
        };
    };

    config = lib.mkIf config.hostSettings.mullvad.enable {
        services.mullvad-vpn = {
            enable = true;

            # Install the GUI as well; the daemon is `pkgs.mullvad` and is
            # selected by default.  Do not set `package = pkgs.mullvad-vpn`
            # anymore: in current nixpkgs that is the GUI-only package and
            # does not contain `mullvad-daemon`.
            gui.enable = true;

            # Do not enable early boot blocking.  If mullvad-daemon fails to
            # start (for example because D-Bus is unavailable), the firewall
            # stays in "block all traffic" mode and the machine has no
            # network at all.
            # enableEarlyBootBlocking = true;
        };
    };
}
