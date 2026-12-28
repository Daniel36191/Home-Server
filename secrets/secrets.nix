let
  ## Host public ssh key foubd by cat /etc/ssh/ssh_host_ed25519_key.pub
  lillypond = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ7DNe+NVZ74xIdEWxSOWxXkK/p+8JXtunLE+TTJXXpO";
  lillylake = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGF0hZeth6aZ5cLaXmCYG3ORKR0MfiuomWeCJQy8N29f";
  systems = [
    lillypond
    lillylake
  ];
in
{
  ## Make new files/edit with agenixedit file.age

  ## SSH
  "ssh-lillypond.age".publicKeys = systems;
  "ssh-lillylake.age".publicKeys = systems;

  ## CopyParty users
  "copyparty-user-daniel.age".publicKeys = systems;

  ## Nextcloud Users
  "nextcloud-user-admin.age".publicKeys = systems;

  ## Tailscale
  "tailscale-user-lillypond.age".publicKeys = systems;
  "tailscale-user-lillylake.age".publicKeys = systems;

  ## Jellyfin
  "jellyfin-api-jellarr.age".publicKeys = systems;
  "jellyfin-user-admin.age".publicKeys = systems;
  "jellyfin-user-family.age".publicKeys = systems;

  ## Authentik
  "authentik-env.age".publicKeys = systems;

  ## Cloudflared
  "cloudflared-token.age".publicKeys = systems;
  "cloudflared-creds.age".publicKeys = systems;

  ## Radicale
  "radicale-creds.age".publicKeys = systems;

  ## Vaultwarden
  "vaultwarden-admin-token.age".publicKeys = systems;

  ## Minecraft
  "minecraft-rcon.age".publicKeys = systems;

  ## Forgejo
  "authentikClientSecret.age".publicKeys = systems;
  "forgejo-runner-token.age".publicKeys = systems;
  "forgesync.age".publicKeys = systems;

  ## Wireguard
  "wg-home-private.age".publicKeys = systems;

  ## Immich
  "immich-kiosk.age".publicKeys = systems;
  "immich-kiosk-openweather.age".publicKeys = systems;
  "immich-kiosk-city.age".publicKeys = systems;
  "immich-kiosk-lat.age".publicKeys = systems;
  "immich-kiosk-lon.age".publicKeys = systems;

  "authentik-client-id-logging.age".publicKeys = systems;
  "authentik-client-secret-logging.age".publicKeys = systems;
  "logs_secret_key.age".publicKeys = systems;

}
