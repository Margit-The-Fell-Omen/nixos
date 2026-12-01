{
    osConfig,
    lib,
    ...
}: {
    config = lib.mkIf osConfig.hostSettings.mullvad.enable {
        programs.mullvad-vpn = {
            enable = true;
            package = null; # installed by system module
            settings = {
                # Do not auto-connect at login.  When the VPN cannot connect,
                # Mullvad's kill switch blocks all traffic, which makes the
                # machine look like it has no internet at all.
                autoConnect = false;
                startMinimized = true;
            };
        };
    };
}
