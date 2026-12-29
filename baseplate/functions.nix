{
  nixpkgs,
  modulesFolder,
  hostsFolder,
  ...
}:
let
  lib = nixpkgs.lib;
in
with lib;
let
  allFiles = d: lib.filesystem.listFilesRecursive d;
  allNixFiles = builtins.filter (p: lib.hasSuffix ".nix" (toString p)) (allFiles modulesFolder);
  nixFiles = builtins.filter (
    p:
    let
      s = toString p;
    in
    !(lib.hasInfix "wip-modules" s) && !(lib.hasInfix "extra-configs" s)
  ) allNixFiles;

  ######################
  ## Generate Modules ##
  ######################
  parseFile =
    path:
    let
      str = toString path;
      relPath = builtins.elemAt (builtins.split "/modules/" str) 2;
      segs = lib.splitString "/" relPath;
      rest = builtins.tail segs; # drop section
      stem = lib.removeSuffix ".nix" (lib.last rest);
      group = if builtins.length rest > 1 then builtins.head rest else null;
    in
    {
      inherit stem group;
      depth = builtins.length rest;
    };
  parsed = map parseFile nixFiles;
  roots = builtins.filter (p: p.depth == 1) parsed;
  nested = builtins.filter (p: p.depth == 2) parsed;
  combined = roots ++ nested;
  servicesList = lib.unique (map (p: p.stem) combined);

  generateModuleOptions =
    with lib;
    listToAttrs (
      map (name: {
        name = name;
        value = {
          enable = mkEnableOption "${name}";
          proxy = {
            enable = mkEnableOption "Enable Proxy";
            port = mkOption { default = 0; };
            secure = mkOption { default = true; };
            anubis = mkOption { default = false; };
            authentikAuth = mkOption { default = false; }; # Use authentik proxy auth for protection
            domain = mkOption { default = "${name}"; };
            public = mkOption { default = false; };
            default = mkOption { default = false; };
          };

          fail2ban = {
            enable = mkEnableOption "Enable Fail2Ban";
            matchRegx = mkOption { default = ""; };
            logFile = mkOption { default = ""; };
          };

          homepage = {
            abbr = mkOption { default = "${toUpper (substring 0 2 name)}"; };
            homepage = mkOption { default = false; };
            icon = mkOption { default = "${name}"; };
          };

          data = {
            owner = mkOption { default = "${name}"; };
            dataDirectory = mkOption { default = "/services/${name}"; };
          };

        };
      }) servicesList
    );

  ##############
  ## SSH Keys ##
  ##############
  nixConfigFiles = builtins.filter (p: lib.hasSuffix "config.nix" (toString p)) (
    allFiles hostsFolder
  );
  hostSSHKeys = lib.forEach nixConfigFiles (p: (import p { pkgs = nixpkgs; }).host.sshPublicKey);

  ############
  ## MkHost ##
  ############
  mkHost =
    imports: host: extraNixModules: extraHmImports:
    lib.nixosSystem {
      system = imports.system;
      specialArgs = imports.commonArgs // {
        inherit host;
      };
      modules = [
        {
          nixpkgs.config.allowUnfree = true;
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "backup";
            extraSpecialArgs = imports.commonArgs // {
              inherit host;
            };
            users.${host}.imports = imports.commonHmModules ++ extraHmImports ++ [ ];
          };
        }
      ]
      ++ imports.commonNixModules
      ++ extraNixModules;
    };
in
{
  inherit generateModuleOptions;
  inherit hostSSHKeys;
  inherit mkHost;
  inherit nixFiles;
}
