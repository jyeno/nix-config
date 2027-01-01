{ inputs, self, ... }:
{
  # Manage KDE Plasma with Home Manager
  # https://github.com/nix-community/plasma-manager
  flake-file.inputs.plasma-manager = {
    url = "github:nix-community/plasma-manager/trunk";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules = {
    homeManager.plasma-manager = {
      imports = [
        inputs.plasma-manager.homeModules.plasma-manager
      ];
    };

    nixos.desktop-plasma =
      { pkgs, ... }:
      {
        home-manager.sharedModules = [
          self.modules.homeManager.desktop-plasma
        ];

        # TODO check bug https://github.com/nix-community/stylix/issues/1092
        services.desktopManager.plasma6.enable = true;

        services.displayManager = {
          defaultSession = "plasma";
          plasma-login-manager.enable = true;
        };

        environment.plasma6.excludePackages = with pkgs.kdePackages; [
          elisa
          khelpcenter
          kmail
          kontact
          konsole
          korganizer
          marble
          oxygen
          print-manager
        ];
      };

    homeManager.desktop-plasma =
      {
        config,
        lib,
        ...
      }:
      let
        userBinds = builtins.listToAttrs (
          builtins.map (
            bind:
            let
              prefix = if bind.mod == "" then "" else "${bind.mod}+";
              getCmdName =
                bind:
                if lib.hasAttr "description" bind.extras then
                  bind.extras.description
                else
                  builtins.baseNameOf (builtins.head (builtins.split " " bind.cmd));
            in
            {
              name = "${bind.mod}-${builtins.concatStringsSep "-" bind.keys}";
              value = {
                name = "Run ${getCmdName bind}";
                key = "${prefix}${builtins.concatStringsSep "+" bind.keys}";
                command = bind.cmd;
              };
            }
          ) config.desktopConstants.keyboard.binds
        );
      in
      {
        imports = [
          self.modules.homeManager.plasma-manager
          self.modules.homeManager.desktop-constants
        ];
        programs.plasma = {
          enable = true;
          overrideConfig = true;
          immutableByDefault = true;
          workspace = {
            clickItemTo = "select";
            # colorScheme, lookAndFeel, and cursor are managed by Stylix (stylix.targets.kde + stylix.cursor)
            iconTheme = "breeze-dark";
            theme = "breeze-dark";
          };
          panels = [
            {
              location = "left";
              hiding = "autohide";
              height = 50;
              floating = false;
              widgets = [
                {
                  kickoff = {
                    sortAlphabetically = true;
                    icon = "nix-snowflake-white";
                  };
                }
                {
                  iconTasks = {
                    launchers = [
                      "applications:com.mitchellh.ghostty.desktop"
                      "applications:steam.desktop"
                      "applications:io.github.kukuruzka165.materialgram.desktop"
                      "applications:org.mozilla.firefox.desktop"
                      "applications:org.qutebrowser.qutebrowser.desktop"
                    ];
                    behavior.showTasks = {
                      onlyInCurrentScreen = true;
                      onlyInCurrentDesktop = true;
                      onlyInCurrentActivity = true;
                    };
                  };
                }
                "org.kde.plasma.marginsseparator"
                "org.kde.plasma.systemtray"
                {
                  digitalClock = {
                    time.format = "24h";
                    calendar = {
                      firstDayOfWeek = "monday";
                      showWeekNumbers = true;
                      plugins = [
                        "holidaysevents"
                        "astronomicalevents"
                      ];
                    };
                  };
                }
                "org.kde.plasma.showdesktop"
              ];
            }
          ];
          window-rules = [
            {
              description = "Plasma Desktop Workspace";
              match.window-class = {
                value = "org.kde.plasmashell";
                type = "exact";
                match-whole = false;
              };
              apply = {
                skippager = {
                  value = true;
                  apply = "force";
                };
                skipswitcher = {
                  value = true;
                  apply = "force";
                };
                skiptaskbar = {
                  value = true;
                  apply = "force";
                };
              };
            }
          ];
          powerdevil = {
            AC = {
              autoSuspend = {
                action = "nothing";
              };
              dimDisplay.enable = true;
              powerProfile = "performance";
              turnOffDisplay.idleTimeout = "never";
            };
            battery = {
              autoSuspend = {
                action = "sleep";
                idleTimeout = 600;
              };
              whenSleepingEnter = "standby";
              dimDisplay = {
                idleTimeout = 300;
              };
              powerProfile = "powerSaving";
              turnOffDisplay = {
                idleTimeout = 600;
              };
            };
            lowBattery = {
              whenLaptopLidClosed = "shutDown";
              powerProfile = "powerSaving";
            };
            batteryLevels = {
              criticalLevel = 3;
              lowLevel = 10;
              criticalAction = "shutDown";
            };
          };
          kscreenlocker.autoLock = true;
          session.sessionRestore.restoreOpenApplicationsOnLogin = "startWithEmptySession";
          hotkeys.commands = userBinds;

          kwin = {
            effects = {
              blur.enable = false;
              dimAdminMode.enable = false;
              wobblyWindows.enable = false;
              minimization.animation = "off";
            };
            nightLight = {
              enable = true;
              mode = "times";
              temperature.night = 2700;
              transitionTime = 30;
              time = {
                morning = "06:30";
                evening = "19:30";
              };
            };
            titlebarButtons = {
              left = [ "more-window-actions" ];
              right = [
                "keep-above-windows"
                "minimize"
                "maximize"
                "close"
              ];
            };
            virtualDesktops = {
              number = 4;
              rows = 1;
              names = [
                "Desktop 1"
                "Desktop 2"
                "Desktop 3"
                "Desktop 4"
              ];
            };
          };

          shortcuts = {
            ksmserver."Lock Session" = [
              "Screensaver"
              "Meta+Ctrl+Alt+L"
            ];
            kwin = {
              "Switch One Desktop to the Left" = "Ctrl+Alt+Left";
              "Switch One Desktop to the Right" = "Ctrl+Alt+Right";
              "Window Close" = "Alt+F4\tMeta+Q";
              "Kill Window" = "Meta+Ctrl+Esc\tCtrl+Alt+Esc";
              "Expose" = "Ctrl+F9\tMeta+A";
              "Window Maximize" = "Meta+PgUp\tMeta+Up";
              "Window Quick Tile Top" = "none";
              "Window One Desktop to the Left" = "Meta+Ctrl+Shift+Left\tCtrl+Alt+Shift+Left";
              "Window One Desktop to the Right" = "Meta+Ctrl+Shift+Right\tCtrl+Alt+Shift+Right";
              "Switch Window Down" = "Meta+J";
              "Switch Window Left" = "Meta+H";
              "Switch Window Right" = "Meta+L";
              "Switch Window Up" = "Meta+K";
            };
            mediacontrol.playpausemedia = "Media Play\tCtrl+Alt+D";
            plasmashell = {
              "manage activities" = "none";
              "switch to next activity" = "Meta+Tab";
            };
          };

          input = {
            keyboard =
              let
                inherit (config.desktopConstants) keyboard;
              in
              {
                inherit (keyboard) repeatDelay repeatRate;

                layouts =
                  let
                    layouts = lib.splitString "," keyboard.xkb.layout;
                    variants = lib.splitString "," keyboard.xkb.variant;
                  in
                  lib.zipListsWith (l: v: {
                    layout = l;
                    variant = v;
                  }) layouts variants;
                options = lib.splitString "," keyboard.xkb.options;
              };
          };

          configFile = {
            baloofilerc."Basic Settings".Indexing-Enabled = false;
            PlasmaDiscoverUpdates.Global.RequiredNotificationInterval = -1;
            plasmashellrc."Notification Messages".klipperClearHistoryAskAgain = false;
            ksmserverrc.General.shutdownType = 2;
            kwinrc = {
              MouseBindings = {
                CommandActiveTitlebar2 = "Minimize";
                CommandAllWheel = "Maximize/Restore";
                CommandInactiveTitlebar2 = "Minimize";
                CommandTitlebarWheel = "Previous/Next Desktop";
              };
              Windows = {
                DelayFocusInterval = 0;
                FocusPolicy = "FocusFollowsMouse";
                NextFocusPrefersMouse = true;
              };
            };
            kcminputrc.Mouse.XLbInptAccelProfileFlat = true;
            kded5rc.Module-device_automounter.autoload = false;
            kactivitymanagerdrc = {
              activities = {
                Default = "Default";
                Communication = "Communication";
              };
              activities-icons = {
                Default = "activities";
                Communication = "activities";
              };
              main.currentActivity = "Default";
            };
            spectaclerc = {
              General = {
                clipboardGroup = "PostScreenshotCopyImage";
                launchAction = "UseLastUsedCapturemode";
                rememberSelectionRect = "Always";
              };
              GuiConfig = {
                captureMode = 0;
                includeDecorations = false;
              };
              ImageSave = {
                imageCompressionQuality = 100;
                translatedScreenshotsFolder = "Screenshots";
              };
              VideoSave.translatedScreencastsFolder = "Screencasts";
            };
          };

          dataFile = {
            "dolphin/view_properties/global/.directory" = {
              "Dolphin"."SortRole" = "modificationtime";
              "Dolphin"."ViewMode" = 1;
              "Settings"."HiddenFilesShown" = true;
            };
          };
        };
      };
  };
}
