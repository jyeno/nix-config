{
  flake.modules.generic.systemConstants =
    { lib, ... }:
    {
      options.systemConstants = {
        persistDir = lib.mkOption {
          type = lib.types.str;
          default = "/persist";
          description = "Root directory used for impermanence persistence.";
        };
        mainUser = lib.mkOption {
          type = lib.types.str;
          default = "jyeno";
          description = "Primary user account name for single-user services.";
        };
      };
    };
}
