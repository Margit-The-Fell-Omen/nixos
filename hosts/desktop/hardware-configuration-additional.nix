{
    config,
    lib,
    pkgs,
    ...
}: {
    imports = [
        ./hardware-configuration.nix
    ];

    # Windows 10 data partition (G:).  It lives on the SATA ST1000DM003
    # disk as the second logical partition in the MBR extended container.
    # Mounted read-only; nofail keeps boot working if the disk is absent.
    fileSystems."/mnt/win" = {
        device = "/dev/disk/by-id/ata-ST1000DM003-1CH162_Z1D8T7MB-part6";
        fsType = "ntfs3";
        options = ["ro" "nofail" "umask=022" "windows_names"];
    };

    # here goes all additional hardware configuration you may need
}
