{
  flake.modules.hjem.nodachi-user =
    { inputs, pkgs, ... }:
    {
      programs = {
        bash = {
          enable = true;
          enableCompletion = true;
          historyControl = [ "ignoreboth" ];
          historySize = 1000;
          historyFileSize = 1000;
          historyIgnore = [
            "clear"
            "exit"
          ];
        };

        eza = {
          enable = true;
          git = true;
          icons = "auto";
        };

        firefox = {
          enable = true;
          package = pkgs.firefox;
          policies = {
            AppAutoUpdate = false;
            AutofillAddressEnabled = false;
            AutofillCreditCardEnabled = false;
            BackgroundAppUpdate = false;
            # CaptivePortal = true;
            DisableAppUpdate = true;
            DisableBuiltinPDFViewer = true;
            DisableFeedbackCommands = true;
            DisableFirefoxAccounts = true;
            DisableFirefoxScreenshots = true;
            DisableFirefoxStudies = true;
            DisableFormHistory = false;
            DisablePasswordReveal = true;
            DisablePocket = true;
            DisableProfileImport = true;
            DisableSafeMode = true;
            DisableSetDesktopBackground = true;
            DisableSystemAddonUpdate = true;
            DisableTelemetry = true;
            DNSOverHTTPS = {
              Enabled = true;
              ProviderURL = "https://dns.quad9.net/dns-query";
              Locked = true;
            };
            DontCheckDefaultBrowser = true;
            EnableTrackingProtection = {
              Value = true;
              Locked = true;
              Cryptomining = true;
              Fingerprinting = true;
              EmailTracking = true;
            };
            EncryptedMediaExtensions = {
              Enabled = true;
              Locked = true;
            };
            ExtensionUpdate = true;
            FirefoxHome = {
              Search = false;
              TopSites = false;
              SponsoredTopSites = false;
              Highlights = false;
              Pocket = false;
              SponsoredPocket = false;
              Snippets = false;
              Locked = true;
            };
            FirefoxSuggest = {
              WebSuggestions = false;
              SponsoredSuggestions = false;
              ImproveSuggest = false;
              Locked = true;
            };
            HardwareAcceleration = true;
            Homepage = {
              Locked = true;
              StartPage = "none";
            };
            HttpsOnlyMode = "force_enabled";
            NetworkPrediction = false;
            NewTabPage = true;
            NoDefaultBookmarks = true;
            OfferToSaveLogins = false;
            OverrideFirstRunPage = "";
            OverridePostUpdatePage = "";
            PasswordManagerEnabled = false;
            PDFjs = {
              Enabled = false;
              EnablePermissions = false;
            };
            PopupBlocking = {
              Default = true;
            };
            Permissions = {
              Camera = {
                BlockNewRequests = false;
                Locked = true;
              };
              Microphone = {
                BlockNewRequests = false;
                Locked = true;
              };
              Location = {
                BlockNewRequests = true;
                Locked = true;
              };
              Notifications = {
                BlockNewRequests = true;
                Locked = true;
              };
              Autoplay = {
                Default = "block-audio-video";
                Locked = true;
              };
            };
            PictureInPicture = {
              Enabled = false;
              Locked = true;
            };
            PostQuantumKeyAgreementEnabled = true;
            PrintingEnabled = true;
            SearchBar = "unified";
            SearchSuggestEnabled = false;
            ShowHomeButton = false;
            StartDownloadsInTempDirectory = true;
            SanitizeOnShutdown = {
              Cache = true;
              Cookies = true;
              History = true;
              Sessions = true;
              SiteSettings = true;
              Locked = true;
            };
            UserMessaging = {
              ExtensionRecommendations = false;
              FeatureRecommendations = false;
              UrlbarInterventions = false;
              SkipOnboarding = true;
              MoreFromMozilla = false;
              FirefoxLabs = false;
              Locked = true;
            };
            UseSystemPrintDialog = true;
            Preferences = {
              "widget.use-xdg-desktop-portal.file-picker" = 1;
              "widget.use-xdg-desktop-portal.location" = 0;
              "widget.use-xdg-desktop-portal.mime-handler" = 1;
              "widget.use-xdg-desktop-portal.open-uri" = 1;
              "widget.use-xdg-desktop-portal.settings" = 1;
            };
          };
          profiles.default = {
            id = 0;
            name = "default";
            path = "default";
            isDefault = true;
          };
          search = {
            profileName = "default";
            engines = {
              "Brave" = {
                urls = [
                  {
                    template = "https://search.brave.com/search";
                    params = [
                      {
                        name = "q";
                        value = "{searchTerms}";
                      }
                      {
                        name = "safesearch";
                        value = "off";
                      }
                    ];
                  }
                ];
                icon = "${pkgs.papirus-icon-theme}/share/icons/Papirus/64x64/apps/brave.svg";
                definedAliases = [ "@br" ];
              };
              "bing".metaData.hidden = true;
              "google".metaData.hidden = true;
              "Bookmarks".metaData.hidden = true;
              "LibRedirect".metaData.hidden = true;
            };
            default = "Brave";
            privateDefault = "Brave";
            order = [
              "Brave"
              "ddg"
            ];
          };
          extensions = {
            force = true;
            packages = with inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}; [
              bitwarden
              aria2-integration
              proton-vpn
              auto-tab-discard
              cookie-autodelete
              darkreader
              libredirect
              linkhints
              skip-redirect
              ublock-origin
              stylus
              violentmonkey
            ];
          };
        };

        gitui.enable = true;

        fzf.enable = true;
        zoxide.enable = true;

        zsh = {
          enable = true;
          autosuggestion = {
            enable = true;
            strategy = [ "history" ];
          };
          history = {
            ignoreAllDups = true;
            ignoreSpace = true;
            size = 1000;
          };
          syntaxHighlighting.enable = true;
          autocd = true;
          enableCompletion = true;
          dotDir = "/home/quinno/.config/zsh";
        };

        yazi = {
          enable = true;
          enableBashIntegration = true;
          enableZshIntegration = true;
          shellWrapperName = "fm";
        };
      };

      services.sshAgent = {
        enable = true;
        defaultMaximumIdentityLifetime = 28800;
      };

      files.".ssh/config".text = ''
        Host github
          HostName github.com
          IdentityFile /home/quinno/.ssh/ssh_id_ed25519_key
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host gitlab.com
          HostName gitlab.com
          IdentityFile /home/quinno/.ssh/id_isc_gitlab
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host codeberg.org
          HostName codeberg.org
          IdentityFile /home/quinno/.ssh/id_codeberg
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host capuchin-us-ne
          HostName 5.161.179.69
          IdentityFile /home/quinno/.ssh/id_codeberg
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host kogatana
          HostName kogatana
          IdentityFile /home/quinno/.ssh/id_codeberg
          IdentitiesOnly yes
          AddKeysToAgent yes

        Host sk
          IdentityFile /home/quinno/.config/ssh/id_ed25519_key_sk

        Host *
          AddKeysToAgent confirm
          Compression no
          ControlMaster no
          ControlPath /home/quinno/.config/ssh/master-%r@%n:%p
          ControlPersist no
          ForwardAgent no
          HashKnownHosts yes
          IdentitiesOnly yes
          ServerAliveCountMax 3
          ServerAliveInterval 0
          UserKnownHostsFile /home/quinno/.config/ssh/known_hosts
      '';
    };
}
