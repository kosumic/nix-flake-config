{
  config,
  invocateurSource,
  homeProfile,
  lib,
  pkgs,
  ...
}: {
  imports = [(invocateurSource + "/nix/home-manager.nix")];

  home.packages = [pkgs.herdr pkgs.herdr-core];

  # Seatbelt's filesystem helper must re-exec Codex through its store path.
  programs.fish.shellAliases = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    codex = lib.getExe pkgs.codex;
  };

  services.invocateur = {
    multiplexer = lib.mkDefault "herdr";
    workspaceName = lib.mkDefault "{repository}#{issue_number} {agent_name}";
    tabName = lib.mkDefault "issue-{comment_id}";
    enable = lib.mkDefault (builtins.elem homeProfile ["kosumi" "mini"]);
    package = pkgs.callPackage (invocateurSource + "/package.nix") {};
    herdrPackage = pkgs.herdr;
    botName = lib.mkDefault "invo";
    useHostnameAsBotName = lib.mkDefault true;
    agent = lib.mkDefault "codex";
    agentArgs = lib.mkDefault [
      "--model"
      "gpt-6.1-sol"
      "-c"
      "model_reasoning_effort=\"high\""
    ];
    acknowledgementMessage = lib.mkDefault "🪄 [Invocateur](https://github.com/kosumic/invocateur) started {agent} for this task.\n\nTriggered by {comment_url}.";
    ciRepositories = ["whip" "GoVue" "invocateur" "gymami" "tradingVibe"];
    reposDirectory = lib.mkDefault "${config.home.homeDirectory}/repos";
    repositories = lib.mkIf (homeProfile == "mini") {
      "kosumic/whip" = "${config.home.homeDirectory}/repos/whip";
    };
    pollInterval = lib.mkDefault 60;
  };

  xdg.configFile."herdr/config.toml".text = ''
    [terminal]
    default_shell = "${lib.getExe pkgs.fish}"

    [keys]
    prefix = "ctrl+a"

    [theme]
    name = "tokyo-night"

    [ui]
    agent_panel_sort = "priority"

    [ui.toast]
    delivery = "system"

    [experimental]
    kitty_graphics = true
  '';
}
