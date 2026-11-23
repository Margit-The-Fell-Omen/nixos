{
    config,
    lib,
    ...
}: {
    config.programs.nixvim = lib.mkIf config.userSettings.nixvim.enable {
        plugins.render-markdown = {
            enable = true;
            settings = {
                enabled = true;
            };
        };

        keymaps = [
            {
                mode = "n";
                key = "<leader>mp";
                action = "<CMD>RenderMarkdown toggle<CR>";
                options.desc = "[M]arkdown [p]review toggle";
            }
        ];
    };
}
