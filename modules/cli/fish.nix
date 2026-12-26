{ self, ... }:
{
  flake.modules.nixos.cli-fish = {
    programs.fish = {
      enable = true;
      vendor = {
        completions.enable = true;
        config.enable = true;
        functions.enable = true;
      };
    };
  };

  flake.modules.homeManager.cli-fish =
    { lib, pkgs, ... }:
    {
      imports = [
        (self.lib.mkHomePersistence {
          directories = [ (self.lib.privateDir ".local/share/fish") ];
        })
      ];

      programs.fish = {
        enable = true;
        functions.nfu = {
          description = "Update flake inputs, skipping inputs from NFU_EXCLUDE and --exclude/-e";
          body = ''
            set -l excludes
            set -l nix_args
            set -l parsing_excludes false
            set -l expect_exclude false
            set -l stop_opts false
            set -l has_positional false
            set -l ignore_env false

            for arg in $argv
              if test $stop_opts = true
                set -a nix_args $arg
                set has_positional true
                continue
              end

              switch $arg
                case --
                  if test $expect_exclude = true
                    echo "nfu: --exclude requires at least one flake input name" >&2
                    return 1
                  end
                  set stop_opts true
                  set parsing_excludes false
                case -h --help
                  printf '%s\n' \
                    "Usage: nfu [OPTIONS] [NIX_FLAKE_UPDATE_ARGS...]" \
                    "" \
                    "Update flake inputs, optionally excluding specific inputs." \
                    "" \
                    "Options:" \
                    "  -e, --exclude <input>...  Skip one or more flake inputs (space-, comma-separated, or repeated)" \
                    "  -a, --all                 Ignore NFU_EXCLUDE for this run" \
                    "  -h, --help                Show this help message and exit" \
                    "" \
                    "Environment:" \
                    "  NFU_EXCLUDE               Space- or comma-separated list of flake inputs to skip by default" \
                    "                            (merged with --exclude; bypassed when updating explicit inputs or with --all)" \
                    "" \
                    "Examples:" \
                    "  nfu                                      Update all inputs (skipping NFU_EXCLUDE if set)" \
                    "  nfu --all                                Update all inputs, ignoring NFU_EXCLUDE" \
                    "  nfu nixpkgs home-manager                 Update only the listed inputs" \
                    "  nfu --exclude niri-spicy                 Exclude niri-spicy (in addition to NFU_EXCLUDE)" \
                    "  nfu -e secrets,niri-spicy                Comma-separated exclusions" \
                    "  nfu -e niri-spicy --commit-lock-file     Combine with nix flake update flags"
                  return 0
                case -a --all
                  if test $expect_exclude = true
                    echo "nfu: --exclude requires at least one flake input name" >&2
                    return 1
                  end
                  set parsing_excludes false
                  set ignore_env true
                case -e --exclude
                  if test $expect_exclude = true
                    echo "nfu: --exclude requires at least one flake input name" >&2
                    return 1
                  end
                  set parsing_excludes true
                  set expect_exclude true
                case '--exclude=*' '-e=*'
                  if test $expect_exclude = true
                    echo "nfu: --exclude requires at least one flake input name" >&2
                    return 1
                  end
                  set parsing_excludes false
                  set -l val (string replace -r -- '^(-e|--exclude)=' "" $arg)
                  if test -z "$val"
                    echo "nfu: --exclude requires at least one flake input name" >&2
                    return 1
                  end
                  set -a excludes (string split -n ',' -- $val)
                case '-*'
                  if test $expect_exclude = true
                    echo "nfu: --exclude requires at least one flake input name" >&2
                    return 1
                  end
                  set parsing_excludes false
                  set -a nix_args $arg
                case '*'
                  if test $parsing_excludes = true
                    set expect_exclude false
                    set -a excludes (string split -n ',' -- $arg)
                  else
                    set -a nix_args $arg
                    set has_positional true
                  end
              end
            end

            if test $expect_exclude = true
              echo "nfu: --exclude requires at least one flake input name" >&2
              return 1
            end

            if test $ignore_env = false -a $has_positional = false -a -n "$NFU_EXCLUDE"
              set -a excludes (string match -ra '[^,[:space:]]+' -- "$NFU_EXCLUDE")
            end

            if test (count $excludes) -eq 0
              nix flake update $nix_args
              return $status
            end

            set -l metadata (nix flake metadata --json)
            or return 1

            set -l inputs (printf '%s\n' $metadata | ${lib.getExe pkgs.jq} -r '.locks.nodes.root.inputs | keys[] | select(. as $k | $ARGS.positional | index($k) | not)' --args $excludes)
            or return 1

            if test (count $inputs) -eq 0
              echo "No flake inputs left to update."
              return 0
            end

            nix flake update $nix_args $inputs
          '';
        };
        functions.sd-wifi = {
          description = "Pre-configure an iwd Wi-Fi profile on a flashed NixOS SD card";
          body = ''
            argparse 'h/help' 'd/device=' 'l/label=' 'c/copy=' -- $argv
            or return 1

            if set -q _flag_help
              printf '%s\n' \
                "Usage: sd-wifi [OPTIONS] [SSID [PASSPHRASE]]" \
                "" \
                "Write an iwd Wi-Fi .psk profile directly to a flashed SD card." \
                "" \
                "Options:" \
                "  -l, --label <label>    Target partition label (default: NIXOS_SD)" \
                "  -d, --device <path>    Target block device (overrides --label)" \
                "  -c, --copy <file.psk>  Copy an existing .psk file (e.g. from /var/lib/iwd)" \
                "  -h, --help             Show this help message and exit" \
                "" \
                "Examples:" \
                "  sd-wifi                                   Prompt for SSID and hidden passphrase" \
                "  sd-wifi MyWiFi                            Prompt for hidden passphrase" \
                "  sd-wifi -c /var/lib/iwd/MyWiFi.psk        Copy an existing iwd profile" \
                "  sd-wifi -d /dev/mmcblk0p2 MyWiFi          Target a specific device"
              return 0
            end

            set -l label NIXOS_SD
            if set -q _flag_label
              set label $_flag_label
            end

            set -l device "/dev/disk/by-label/$label"
            if set -q _flag_device
              set device $_flag_device
            end

            set -l filename ""
            set -l passphrase ""

            if set -q _flag_copy
              if not sudo test -f "$_flag_copy"
                echo "sd-wifi: file not found: $_flag_copy" >&2
                return 1
              end
              set filename (path basename -- "$_flag_copy")
            else
              set -l ssid ""
              if test (count $argv) -ge 1
                set ssid $argv[1]
              else
                read -P "SSID: " ssid
                or return 1
              end

              if test -z "$ssid"
                echo "sd-wifi: SSID cannot be empty" >&2
                return 1
              end

              if test (count $argv) -ge 2
                set passphrase $argv[2]
              else
                read -s -P "Passphrase: " passphrase
                or return 1
              end

              if test -z "$passphrase"
                echo "sd-wifi: passphrase cannot be empty" >&2
                return 1
              end

              if string match -qr '^[A-Za-z0-9 _-]+$' -- "$ssid"
                set filename "$ssid.psk"
              else
                set -l hex (printf '%s' "$ssid" | od -An -vtx1 | tr -d ' \n')
                set filename "=$hex.psk"
              end
            end

            if not test -b "$device"
              echo "sd-wifi: block device not found: $device" >&2
              return 1
            end

            set -l mounted_by_us false
            set -l mnt (findmnt -n -o TARGET --source "$device" 2>/dev/null | head -n 1)
            if test -z "$mnt"
              set mnt (mktemp -d /tmp/sd-wifi.XXXXXX)
              or return 1
              if not sudo mount "$device" "$mnt"
                rmdir "$mnt"
                return 1
              end
              set mounted_by_us true
            end

            set -l rc 0
            set -l target "$mnt/var/lib/iwd/$filename"
            sudo install -d -m 0700 -o root -g root "$mnt/var/lib/iwd"
            or set rc 1

            if test $rc -eq 0
              if set -q _flag_copy
                sudo install -m 0600 -o root -g root "$_flag_copy" "$target"
                or set rc 1
              else
                sudo install -m 0600 -o root -g root /dev/null "$target"
                and printf '[Security]\nPassphrase=%s\n\n[Settings]\nAutoConnect=true\n' "$passphrase" | sudo tee "$target" >/dev/null
                or set rc 1
              end
            end

            if test $rc -eq 0
              sudo sync
            end

            if test $mounted_by_us = true
              sudo umount "$mnt"
              or set rc 1
              rmdir "$mnt"
            end

            if test $rc -eq 0
              echo "Installed /var/lib/iwd/$filename on $device"
            end
            return $rc
          '';
        };
        shellAliases = {
          grep = "rg --color=auto";
          cat = "bat --style=plain --paging=never";
          la = "eza -a --color=always --group-directories-first --grid";
          ls = "eza --color=always --group-directories-first --grid";
          ll = "eza -l --color=always --group-directories-first --octal-permissions";
          lt = "eza -aT --color=always --group-directories-first";
          tree = "eza -T --all --git-ignore";
          s = "fzf";
          top = "${pkgs.lib.getExe pkgs.btop}";
          down = "aria2c (wl-paste)";
          ports = "${pkgs.lib.getExe pkgs.unixtools.netstat} -tulanp";
          serve = "python -m http.server";
          nrs = "nixos-rebuild --ask-sudo-password switch --flake . &| ${pkgs.lib.getExe pkgs.nix-output-monitor}";
          nrt = "nixos-rebuild --ask-sudo-password test --flake . &| ${pkgs.lib.getExe pkgs.nix-output-monitor}";
          npkgs = "nix search nixpkgs";
          ttm = "${pkgs.lib.getExe pkgs.tt} -quotes en";
          q = "exit";
        };
        plugins = with pkgs.fishPlugins; [
          {
            name = "done";
            inherit (done) src;
          }
          {
            name = "fish-fzf";
            inherit (fzf-fish) src;
          }
          {
            name = "puffer";
            inherit (puffer) src;
          }
          {
            name = "autopair";
            inherit (autopair) src;
          }
          {
            name = "colored-man-pages";
            inherit (colored-man-pages) src;
          }
          {
            name = "z";
            inherit (z) src;
          }
        ];
        interactiveShellInit = ''
          function 0x0
            for file in $argv
              curl -F file=@$file http://0x0.st
            end
          end

          function play
            if count $argv > /dev/null
              mpv --loop --ytdl-format=bestaudio ytdl://ytsearch:(echo $argv | tr ' ' '+')
            else
              mpv --loop --demuxer-max-bytes=1612Mib (wl-paste)
            end
          end

          function mkd
            mkdir -p $argv[1]
            cd $argv[1]
          end

          function nrun
            nix-shell -p $argv[1] --run "$argv[1] $argv[2..-1]"
          end

          function fish_user_key_bindings
            fish_vi_key_bindings
          end

          set fish_greeting
          set -g man_blink -o red
          set -g man_bold -o green
          set -g man_standout -b black white
          set -g man_underline -u cyan
        '';
      };
      programs.nix-index.enableFishIntegration = true;

      programs.starship = {
        enable = true;
        enableFishIntegration = true;
        enableTransience = true;
        settings = {
          add_newline = false;

          character = {
            success_symbol = "[>](bold green)$username$directory(bold green)";
            vicmd_symbol = "[<](bold yellow)$username$directory(bold green)";
            vimcmd_visual_symbol = "[V<](bold yellow)$username$directory(bold green)";
            vimcmd_replace_symbol = "[C<](bold yellow)$username$directory(bold green)";
            error_symbol = "[>](bold red)$username$directory(bold red)";
          };

          shell = {
            disabled = false;
            format = "$indicator";
            fish_indicator = "(bright-white) ";
            bash_indicator = "(bright-white) ";
          };

          nix_shell = {
            symbol = "";
            format = "[$symbol]($style) ";
            style = "bright-purple bold";
          };
        };
      };
    };
}
