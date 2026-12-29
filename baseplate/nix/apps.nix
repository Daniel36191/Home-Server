{
  pkgs,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    kitty
    git
    lazygit
    micro
    nh
    neovim
    nixfmt
    nixd
    nil
    zellij
  ];
}
