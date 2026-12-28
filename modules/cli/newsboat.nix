{ self, ... }:
{
  flake.modules.homeManager.cli-newsboat =
    { ... }:
    {
      imports = [
        (self.lib.mkHomePersistence {
          directories = [ ".local/share/newsboat" ];
        })
      ];

      programs.newsboat = {
        enable = true;
        autoReload = true;
        extraConfig = ''
          reload-threads 8
          cleanup-on-quit yes

          bind-key j next
          bind-key k prev
          bind-key l open
          bind-key h quit
          bind-key G end
          bind-key g home
          bind-key J next-feed
          bind-key K prev-feed
          bind-key j down article
          bind-key k up article
          bind-key J next article
          bind-key K prev article
        '';
        urls =
          let
            url-tags = url: tags: {
              inherit tags url;
            };
          in
          [
            # Rust
            (url-tags "https://blog.rust-lang.org/feed" [
              "rust"
              "blog"
            ])
            (url-tags "https://this-week-in-rust.org/rss.xml" [
              "rust"
              "group"
              "blog"
            ])
            (url-tags "https://without.boats/index.xml" [
              "rust"
              "blog"
            ])
            (url-tags "https://fasterthanli.me/index.xml" [
              "how computer works"
              "rust"
              "blog"
            ])
            (url-tags "https://www.sheshbabu.com/atom" [
              "rust"
              "blog"
            ])
            (url-tags "https://www.wezm.net/v2/rss.xml" [ "rust" ])
            (url-tags "https://blog.kodewerx.org/feeds/posts/default" [
              "blog"
              "rust"
            ])
            (url-tags "https://cliffle.com/rss.xml" [
              "rust"
              "OS"
              "blog"
            ])
            (url-tags "https://rustacean-station.org/podcast.rss" [
              "rust"
              "podcast"
            ])

            # Zig
            (url-tags "https://ziglang.org/news/index.xml" [
              "zig"
              "blog"
            ])
            (url-tags "https://andrewkelley.me/rss.xml" [
              "zig"
              "blog"
            ])
            (url-tags "https://matklad.github.io/feed.xml" [
              "zig"
              "blog"
            ])
            (url-tags "https://mitchellh.com/feed.xml" [
              "zig"
              "systems"
              "blog"
            ])

            # OS & Systems / Kernel
            (url-tags "https://osblog.stephenmarz.com/feed.rss" [ "OS" ])
            (url-tags "https://www.redox-os.org/news/index.xml" [
              "OS"
              "rust"
              "blog"
            ])
            (url-tags "https://planet.kernel.org/rss20.xml" [
              "OS"
              "linux"
              "group"
            ])
            (url-tags "https://www.osnews.com/feed/" [
              "OS"
              "news"
            ])
            (url-tags "https://lwn.net/headlines/rss" [
              "OS"
              "linux"
              "systems"
            ])
            (url-tags "https://www.brendangregg.com/blog/rss.xml" [
              "OS"
              "linux"
              "systems"
              "blog"
            ])
            (url-tags "https://notes.eatonphil.com/rss.xml" [
              "OS"
              "systems"
              "blog"
            ])
            (url-tags "https://jvns.ca/atom.xml" [
              "linux"
              "systems"
              "blog"
            ])
            (url-tags "https://feeds.transistor.fm/oxide-and-friends" [
              "rust"
              "systems"
              "podcast"
            ])

            # NixOS & Linux
            (url-tags "https://discourse.nixos.org/c/announcements/8.rss" [
              "nixos"
              "linux"
            ])
            (url-tags "https://xeiaso.net/blog.rss" [
              "nixos"
              "systems"
              "blog"
            ])
            (url-tags "https://planet.kde.org/global/atom.xml/" [
              "blog"
              "kde"
              "group"
            ])

            # C / C++
            (url-tags "https://drewdevault.com/blog/index.xml" [
              "blog"
              "C"
            ])
            (url-tags "https://fabiensanglard.net/rss.xml" [
              "cpp"
              "gaming"
              "blog"
            ])
            (url-tags "https://tristanbrindle.com/feed.xml" [
              "cpp"
              "blog"
            ])
            (url-tags "https://herbsutter.com/feed" [
              "cpp"
              "blog"
            ])
            (url-tags "https://arne-mertz.de/feed" [
              "cpp"
              "blog"
            ])
            (url-tags "https://akrzemi1.wordpress.com/feed/" [
              "cpp"
              "blog"
            ])
            (url-tags "https://isocpp.org/blog/rss/category/articles-books" [
              "cpp"
              "group"
              "blog"
            ])
            (url-tags "https://isocpp.org/blog/rss/category/news" [
              "cpp"
              "group"
              "blog"
            ])
            (url-tags "https://feeds.feedburner.com/CppWeekly" [
              "podcast"
              "cpp"
            ])

            # Gaming & Hardware
            (url-tags "https://www.gamingonlinux.com/article_rss.php" [
              "linux"
              "gaming"
            ])
            (url-tags "https://www.phoronix.com/rss.php" [
              "linux"
              "hardware"
              "gaming"
            ])
            (url-tags "https://store.steampowered.com/feeds/news/app/1422450/" [
              "gaming"
              "deadlock"
            ])

            # General Tech, Blogs & Podcasts
            (url-tags "https://lobste.rs/rss" [
              "tech"
              "group"
            ])
            (url-tags "https://foonathan.net/feed.xml" [ "blog" ])
            (url-tags "https://deterministic.space/feed.xml" [ "blog" ])
            (url-tags "https://mariusbancila.ro/blog/feed/" [ "blog" ])
            (url-tags "https://maxliani.wordpress.com/feed.xml" [ "blog" ])
            (url-tags "https://blog.gabrielmajeri.ro/feed.xml" [ "blog" ])
            (url-tags "https://toscalix.com/feed" [ "blog" ])
            (url-tags "https://h313.info/feed.xml" [ "blog" ])
            (url-tags "https://lukesmith.xyz/rss.xml" [ "blog" ])
            (url-tags "https://feeds.feedburner.com/ProgrammingThrowdown" [
              "podcast"
              "prog"
            ])
            (url-tags "https://feeds.feedburner.com/misesaudiobooks" [
              "podcast"
              "libertarian"
            ])
            (url-tags "https://anchor.fm/s/8d823ec/podcast/rss" [ "podcast" ])
            (url-tags "https://getmonero.org/feed.xml" [
              "cryptocurrency"
              "monero"
            ])
          ];
      };
    };
}
