{
  config,
  lib,
  ...
}:
with lib;
let
  mod = config.modules.immich-kiosk;
in
{
  options.modules.immich-kiosk.settings = {
    optomize = mkOption { default = false; };
    duration = mkOption { default = "30"; };
    layout = mkOption { default = "split"; };
    ui = mkOption { default = true; };
  };
  config = mkIf mod.enable {
    services.immich-kiosk = {
      enable = true;
      openFirewall = true;
      settings = {
        kiosk.port = mod.proxy.port;
        immich_url = "http://127.0.0.1:${toString config.modules.immich.proxy.port}";
        immich_api_key._secret = config.age.secrets.immich-kiosk.path;
        # weather.locations = [ ## Broken Temps
        #   {
        #     name._secret = config.age.secrets.immich-kiosk-city.path;
        #     lat._secret = config.age.secrets.immich-kiosk-lat.path;
        #     lon._secret = config.age.secrets.immich-kiosk-lon.path;
        #     api._secret = config.age.secrets.immich-kiosk-openweather.path;
        #     round_temperature = true;
        #     unit = "standard";
        #     lang = "en";
        #     show = {
        #       humidity = false;
        #       wind = false;
        #     };
        #     default = true;
        #   }
        # ];
        filter_favorites = true;

        duration = mod.settings.duration;
        layout = mod.settings.layout;
        transition = if mod.settings.optomize then "none" else "fade";
        background_blur = !mod.settings.optomize;
        optimize_images = mod.settings.optomize;
        hide_cursor = true;

        frame_padding = [
          30 # Top
          25 # Right
          5 # Left
          20 # Bottom
        ];

        show_time = mod.settings.ui;
        time_format = 12;
        show_am_pm = false;
        show_date = mod.settings.ui;
        show_image_date = mod.settings.ui;
        show_image_location = mod.settings.ui;

      };
    };
  };
}
