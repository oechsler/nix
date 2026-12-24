# Browser Configuration (Firefox-compatible browsers)
#
# This module configures the selected Firefox-compatible browser.
#
# Features:
# - Catppuccin color scheme (Firefox integration where supported)
# - Privacy-focused extensions (uBlock Origin, Bitwarden)
# - KDE Plasma integration (media controls, downloads, tabs)
# - Custom toolbar layout
# - DuckDuckGo as default search engine
# - System-language preference for web content
# - New tab override
#
# Extensions:
# - firefox-color - Catppuccin theme
# - darkreader - Dark mode support
# - ublock-origin - Ad blocker
# - proton-pass - Password manager
# - new-tab-override - Custom new tab page
# - plasma-integration (KDE only) - Desktop integration
#
# Search:
# - Default: DuckDuckGo
# - Hidden: Google, Bing, Amazon, eBay, Wikipedia, LEO, Ecosia, Perplexity
#
# Toolbar layout:
#   Back | Forward | Reload | Spacer | URL bar | Spacer | Downloads | Proton Pass

{
  pkgs,
  inputs,
  features,
  fonts,
  locale,
  lib,
  config,
  ...
}:

let
  localeParts = lib.splitString "_" (lib.removeSuffix ".UTF-8" locale.language);
  language = builtins.head localeParts;
  region = if lib.length localeParts > 1 then lib.elemAt localeParts 1 else language;
  primaryLocale = "${language}-${region}";
  acceptedLanguages = lib.concatStringsSep "," (
    lib.unique [
      primaryLocale
      language
      "en-US"
      "en"
    ]
  );
  browser = features.desktop.browser.type;
  isFirefox = browser == "firefox";
  firefoxAddons = inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system};
  catppuccinFirefoxThemes = lib.importJSON "${config.catppuccin.sources.firefox}/themes.json";
  catppuccinFirefoxTheme =
    catppuccinFirefoxThemes.${config.catppuccin.flavor}.${config.catppuccin.accent};
  defaultCookieAllowlist = [
    "https://oechsler.it"
    "https://*.oechsler.it"
    "https://oech.it"
    "https://*.oech.it"
  ];
  stylusId = firefoxAddons.stylus.addonId;
  catppuccinUserstylesExport = pkgs.fetchurl {
    url = "https://github.com/catppuccin/userstyles/releases/download/all-userstyles-export/import.json";
    hash = "sha256-rilJnDgMxMHsJ4PHh8Q42cUIW+wAx+jAjLow8hLCeiA=";
  };
  catppuccinUserstylesLibrary = pkgs.fetchurl {
    url = "https://userstyles.catppuccin.com/lib/std/v1.less";
    hash = "sha256-XK9Oqan7Kz81DNyE3+ryl5sPi/OpvV+EkgL7WuLoGfM=";
  };
  # Inlined from compile-catppuccin-userstyles.js — compiles all Catppuccin
  # userstyles with the Stylus worker for the configured flavor/accent and
  # exports their exact URL scopes for Dark Reader exclusions.
  # Note: ''${ escapes Nix interpolation so the literal ${ reaches node.
  compileCatppuccinUserstyles = pkgs.writeText "compile-catppuccin-userstyles.js" ''
    const crypto = require("crypto");
    const fs = require("fs");
    const path = require("path");
    const vm = require("vm");

    const [stylusDir, exportPath, libraryPath, flavor, accent, disabledForPath] = process.argv.slice(2);
    const imported = JSON.parse(fs.readFileSync(exportPath, "utf8"));
    const library = fs.readFileSync(libraryPath, "utf8");
    const darkReaderDisabledFor = new Set();
    const scopeValues = value => Array.isArray(value) ? value : value ? [value] : [];
    const context = vm.createContext({
      console,
      setTimeout,
      clearTimeout,
      performance,
      location: { pathname: "/js/worker.js" },
      navigator: { locks: null },
      close() {},
    });
    context.self = context;
    context.globalThis = context;
    context.importScripts = file => {
      const source = fs.readFileSync(path.join(stylusDir, file), "utf8");
      vm.runInContext(source, context, { filename: file });
    };
    vm.runInContext(fs.readFileSync(path.join(stylusDir, "worker.js"), "utf8"), context, {
      filename: "worker.js",
    });

    function compile(source, preprocessor, vars, id) {
      return new Promise((resolve, reject) => {
        const port = {
          postMessage(message) {
            if (message.err) reject(message.err);
            else resolve(message.res[0]);
          },
        };
        context.onmessage({
          data: { id, args: ["compileUsercss", source, preprocessor, vars, id, true] },
          ports: [port],
        });
      });
    }

    function uuid(namespace) {
      const bytes = crypto.createHash("sha256").update(namespace).digest().subarray(0, 16);
      bytes[6] = (bytes[6] & 0x0f) | 0x50;
      bytes[8] = (bytes[8] & 0x3f) | 0x80;
      const value = bytes.toString("hex");
      return `''${value.slice(0, 8)}-''${value.slice(8, 12)}-''${value.slice(12, 16)}-''${value.slice(16, 20)}-''${value.slice(20)}`;
    }

    (async () => {
      const storage = {
        dbInChromeStorage: true,
        settings: imported[0].settings,
      };
      for (const [offset, original] of imported.slice(1).entries()) {
        const id = offset + 1;
        const style = JSON.parse(JSON.stringify(original));
        const vars = style.usercssData.vars || {};
        if (vars.lightFlavor) vars.lightFlavor.value = "latte";
        if (vars.darkFlavor) vars.darkFlavor.value = flavor;
        if (vars.accentColor) vars.accentColor.value = accent;
        const source = style.sourceCode.replace(
          /@import "https:\/\/userstyles\.catppuccin\.com\/lib\/(?:lib|std\/v1)\.less";/g,
          library,
        ).replace(
          'domain("cinny.in")',
          'domain("cinny.in"), domain("matrix.at.oechsler.it")',
        );
        try {
          style.sections = await compile(source, style.usercssData.preprocessor, vars, id);
        } catch (error) {
          // The rolling export can contain syntax newer than the pinned
          // Stylus compiler. Keep the compatible styles instead of failing
          // the complete Home Manager generation.
          console.error(`Skipping incompatible userstyle: ''${style.name}`, error);
          continue;
        }
        if (!style.sections.length) throw new Error(`''${style.name} compiled without sections`);
        for (const section of style.sections) {
          for (const domain of scopeValues(section.domains)) darkReaderDisabledFor.add(domain);
          for (const url of scopeValues(section.urls)) darkReaderDisabledFor.add(url);
          for (const prefix of scopeValues(section.urlPrefixes)) darkReaderDisabledFor.add(prefix);
          for (const regexp of scopeValues(section.regexps)) {
            darkReaderDisabledFor.add(
              "/" + String(regexp).replace(/\//g, "\\/") + "/",
            );
          }
        }
        style.id = id;
        style._id = uuid(style.usercssData.namespace || style.name);
        style._rev = 1;
        storage[`style-''${id}`] = style;
      }

      fs.writeFileSync(
        disabledForPath,
        JSON.stringify([...darkReaderDisabledFor].sort()),
      );
      process.stdout.write(JSON.stringify(storage));
      process.exit(0);
    })().catch(error => {
      console.error(error);
      process.exit(1);
    });
  '';
  catppuccinUserstylesData =
    pkgs.runCommand "catppuccin-userstyles-data"
      {
        nativeBuildInputs = [
          pkgs.nodejs
          pkgs.unzip
        ];
      }
      ''
        mkdir -p "$out"
        ${pkgs.coreutils}/bin/mkdir stylus
        ${pkgs.unzip}/bin/unzip -q ${firefoxAddons.stylus}/share/mozilla/extensions/'{ec8030f7-c20a-464f-9b0e-13a3a9e97384}'/${stylusId}.xpi -d stylus
        ${pkgs.nodejs}/bin/node ${compileCatppuccinUserstyles} \
         stylus/js \
         ${catppuccinUserstylesExport} \
         ${catppuccinUserstylesLibrary} \
         ${config.catppuccin.flavor} \
         ${config.catppuccin.accent} \
         "$out/darkreader-disabled-for.json" > "$out/storage.js"
      '';
  catppuccinUserstylesStorage = "${catppuccinUserstylesData}/storage.js";
  catppuccinUserstylesDarkReaderDisabledFor = lib.unique (
    builtins.fromJSON (builtins.readFile "${catppuccinUserstylesData}/darkreader-disabled-for.json")
    ++ [ "dash.at.oechsler.it" ]
    ++ features.desktop.browser.darkReaderExclusions
  );
in
{
  #===========================
  # Configuration
  #===========================

  config = lib.mkIf (features.desktop.enable && features.desktop.browser.enable) {
    #---------------------------
    # Selected Browser Configuration
    #---------------------------

    programs.${browser} = {
      enable = true;
      configPath = lib.mkIf isFirefox "${config.xdg.configHome}/mozilla/firefox";
      languagePacks = lib.optional isFirefox language;

      # Configure New Tab Override for newly opened tabs. The extension's
      # managed policy takes precedence over local extension storage.
      policies = {
        # Keep first-party authentication data for our own services while
        # retaining strict tracking protection everywhere else.
        Cookies.Allow = defaultCookieAllowlist ++ features.desktop.browser.cookieAllowlist;
        "3rdparty".Extensions."newtaboverride@agenedia.com" = {
          type = "custom_url";
          url = features.desktop.browser.newTabPage;
        };
      };

      # KDE Plasma integration (media controls, downloads, tabs)
      nativeMessagingHosts = lib.optionals (features.desktop.wm == "kde") [
        pkgs.kdePackages.plasma-browser-integration
      ];

      #---------------------------
      # Default Profile
      #---------------------------
      profiles.default = {
        isDefault = true;
        containersForce = true;
        containers = {
          blue = {
            name = "Blue";
            id = 1;
            color = "blue";
            icon = "circle";
          };
          orange = {
            name = "Orange";
            id = 2;
            color = "orange";
            icon = "circle";
          };
          green = {
            name = "Green";
            id = 3;
            color = "green";
            icon = "circle";
          };
          pink = {
            name = "Pink";
            id = 4;
            color = "pink";
            icon = "circle";
          };
          purple = {
            name = "Purple";
            id = 5;
            color = "purple";
            icon = "circle";
          };
        };

        # Extensions
        extensions = {
          force = true; # Prevent the browser from disabling extensions
          settings."FirefoxColor@mozilla.com" = {
            force = lib.mkForce true;
            settings = {
              firstRunDone = true;
              theme = catppuccinFirefoxTheme;
            };
          };
          settings."addon@darkreader.org" = {
            force = true;
            settings = {
              enabled = config.catppuccin.flavor != "latte";
              # Dark Reader otherwise replaces local storage.js settings with
              # its synchronized settings during startup.
              syncSettings = false;
              detectDarkTheme = true;
              disabledFor = catppuccinUserstylesDarkReaderDisabledFor;
              theme = {
                mode = 1;
                engine = "dynamicTheme";
                brightness = 100;
                contrast = 100;
              };
            };
          };
          packages =
            with inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system};
            [
              firefox-color # catppuccin.firefox
              darkreader
              ublock-origin
              proton-pass
              new-tab-override
              stylus
              catppuccin-web-file-icons
            ]
            ++ lib.optionals (features.desktop.wm == "kde") [
              inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}.plasma-integration
            ];
        };

        # Search configuration
        search = {
          default = features.desktop.browser.searchEngine;
          force = true; # Prevent the browser from changing search engine
          engines = {
            "google".metaData.hidden = true;
            "bing".metaData.hidden = true;
            "mojeek".metaData.hidden = true;
            "startpage".metaData.hidden = true;
            "amazondotcom-de".metaData.hidden = true;
            "ebay".metaData.hidden = true;
            "ebay-de".metaData.hidden = true;
            "wikipedia".metaData.hidden = true;
            "wikipedia (en)".metaData.hidden = true;
            "wikipedia_de".metaData.hidden = true;
            "wikipedia-de".metaData.hidden = true;
            "leo_ende_de".metaData.hidden = true;
            "ecosia".metaData.hidden = true;
            "perplexity".metaData.hidden = true;
          };
        };

        settings = {
          # Prefer system-language content. Firefox additionally gets a
          # localized UI below; LibreWolf keeps its English UI.
          "intl.accept_languages" = acceptedLanguages;

          "browser.toolbars.bookmarks.visibility" = "never";

          "privacy.userContext.enabled" = true;
          "privacy.userContext.ui.enabled" = true;
          "privacy.userContext.newTabContainerOnLeftClick.enabled" = false;
          "browser.link.force_default_user_context_id_for_external_opens" = true;

          # Toolbar layout: back forward reload | spacer | urlbar | spacer | downloads proton-pass
          # To customize toolbar: Right-click toolbar → Customize Toolbar
          "browser.uiCustomization.state" = builtins.toJSON {
            placements = {
              nav-bar = [
                "back-button"
                "forward-button"
                "stop-reload-button"
                "customizableui-special-spring1"
                "urlbar-container"
                "customizableui-special-spring2"
                "downloads-button"
                "78272b6fa58f4a1abaac99321d503a20_proton_me-browser-action"
                "unified-extensions-button"
              ];
              toolbar-menubar = [ "menubar-items" ];
              TabsToolbar = [ "tabbrowser-tabs" ];
              PersonalToolbar = [ "personal-bookmarks" ];
              widget-overflow-fixed-list = [ ];
              unified-extensions-area = [
                "ublock0_raymondhill_net-browser-action"
                "newtaboverride_agenedia_com-browser-action"
              ];
            };
            hidden = [ "addon_darkreader_org-browser-action" ];
            seen = [
              "developer-button"
              "profiler-button"
              "78272b6fa58f4a1abaac99321d503a20_proton_me-browser-action"
              "ublock0_raymondhill_net-browser-action"
              "newtaboverride_agenedia_com-browser-action"
            ];
            dirtyAreaCache = [
              "nav-bar"
              "unified-extensions-area"
            ];
            currentVersion = 21;
            newElementCount = 2;
          };

          "layout.css.prefers-color-scheme.content-override" = 0; # 0 = System
          "ui.systemUsesDarkTheme" = if config.catppuccin.flavor == "latte" then 0 else 1;

          # Home Manager installs extensions into the profile. Keep them enabled
          # without a first-run approval prompt. Firefox Color / Catppuccin
          # settings are written via storage.js, which requires
          # extensions.webextensions.ExtensionStorageIDB.enabled = false.
          # Home Manager sets this automatically when extension settings exist.
          "extensions.autoDisableScopes" = 0;

          # Restore the previous session, including open tabs and windows.
          # The configured new-tab URL is used when no previous session exists.
          "browser.startup.homepage" = features.desktop.browser.newTabPage;
          "browser.startup.page" = 3; # 3 = Restore previous session
          "browser.sessionstore.resume_from_crash" = true;

          # Keep cookies and active web sessions across restarts. Password
          # storage remains disabled below.
          "network.cookie.lifetimePolicy" = 0;
          "privacy.sanitize.sanitizeOnShutdown" = false;
          "privacy.clearOnShutdown.cache" = false;
          "privacy.clearOnShutdown.cookies" = false;
          "privacy.clearOnShutdown.downloads" = false;
          "privacy.clearOnShutdown.formdata" = false;
          "privacy.clearOnShutdown.history" = false;
          "privacy.clearOnShutdown.offlineApps" = false;
          "privacy.clearOnShutdown.sessions" = false;
          "privacy.clearOnShutdown.siteSettings" = false;

          # Vertical tabs with all built-in tools and extension shortcuts unpinned.
          "sidebar.verticalTabs" = true;
          "sidebar.revamp" = true;
          "sidebar.visibility" = "always-show";
          "sidebar.expandOnHover" = false;
          "sidebar.position_start" = true;
          "sidebar.main.tools" = "";

          # DRM content (Netflix, Spotify, etc.)
          "media.eme.enabled" = true;
          "media.gmp-widevinecdm.enabled" = true;

          # Use strict tracking protection globally. The own-service cookie
          # exceptions above keep authentication usable where needed.
          "browser.contentblocking.category" = "strict";
          "privacy.trackingprotection.enabled" = true;
          "privacy.trackingprotection.socialtracking.enabled" = true;
          "privacy.annotate_channels.strict_list.enabled" = true;
          # Keep website color-scheme available; broad FPP still mitigates fingerprinting.
          "privacy.resistFingerprinting" = false;
          "privacy.resistFingerprinting.letterboxing" = false;
          "privacy.fingerprintingProtection" = true;
          "privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme";
          # Allow only LibreWolf's targeted compatibility shims for major site
          # issues; strict tracking protection remains enabled.
          "privacy.antitracking.enableWebcompat" = true;
          "privacy.globalprivacycontrol.enabled" = true;
          "network.http.referer.XOriginTrimmingPolicy" = 2;

          "network.prefetch-next" = false;
          "network.dns.disablePrefetch" = true;
          "network.dns.disablePrefetchFromHTTPS" = true;
          "network.http.speculative-parallel-limit" = 0;

          "browser.urlbar.suggest.searches" = false;
          "browser.urlbar.speculativeConnect.enabled" = false;
          "browser.places.speculativeConnect.enabled" = false;
          "browser.urlbar.suggest.quicksuggest.sponsored" = false;
          "browser.urlbar.suggest.quicksuggest.nonsponsored" = false;
          "browser.urlbar.sponsoredTopSites" = false;
          "browser.urlbar.quicksuggest.enabled" = false;
          "browser.urlbar.quicksuggest.dataCollection.enabled" = false;
          "browser.search.suggest.enabled" = false;

          # Disable Firefox's built-in password manager and its sidebar tool.
          "browser.contextual-password-manager.enabled" = false;
          "signon.rememberSignons" = false;
          "signon.autofillForms" = false;
          "signon.firefoxRelay.feature" = "disabled";
          "browser.formfill.enable" = false;
          "extensions.formautofill.creditCards.enabled" = false;
          "extensions.formautofill.addresses.enabled" = false;

          "datareporting.healthreport.uploadEnabled" = false;
          "datareporting.policy.dataSubmissionEnabled" = false;
          "toolkit.telemetry.enabled" = false;
          "toolkit.telemetry.unified" = false;
          "toolkit.telemetry.archive.enabled" = false;
          "app.shield.optoutstudies.enabled" = false;
          "app.normandy.enabled" = false;
          "app.normandy.api_url" = "";
          "breakpad.reportURL" = "";
          "browser.discovery.enabled" = false;
          "extensions.htmlaboutaddons.recommendations.enabled" = false;

          "network.captive-portal-service.enabled" = false;
          "network.connectivity-service.enabled" = false;

          "dom.security.https_only_mode" = true;
          "dom.security.https_only_mode_ever_enabled" = true;
          "security.ssl.require_safe_negotiation" = true;
          "security.tls.enable_0rtt_data" = false;
          "security.cert_pinning.enforcement_level" = 2;

          "browser.uitour.enabled" = false;
          "permissions.manager.defaultsUrl" = "";
          "network.IDN_show_punycode" = true;
          "dom.disable_window_move_resize" = true;

          "browser.translations.enable" = false;

          # Fonts — always use real font families for web content, regardless of uiStyle
          "font.default.x-western" = "sans-serif";
          "font.default.x-unicode" = "sans-serif";
          "font.name.sans-serif.x-western" = fonts.sansSerif;
          "font.name.sans-serif.x-unicode" = fonts.sansSerif;
          "font.name.serif.x-western" = fonts.serif;
          "font.name.serif.x-unicode" = fonts.serif;
          "font.name.monospace.x-western" = fonts.monospace;
          "font.name.monospace.x-unicode" = fonts.monospace;

          # Use the system resolver instead of DNS over HTTPS.
          "network.trr.mode" = 5;

          # Enable userContent.css for font overrides
          "toolkit.legacyUserProfileCustomizations.stylesheets" = true;

          "extensions.webextensions.ExtensionStorageIDB.enabled" = false;
        }
        // lib.optionalAttrs isFirefox {
          # Firefox has localized language packs; LibreWolf intentionally does
          # not request one because the package only ships its English UI.
          "intl.locale.requested" = language;
        };

        # Override system-ui / inherited fonts so web content stays sans-serif
        # even when the desktop uiStyle is set to monospace.
        userContent = ''
          @-moz-document url-prefix("http://"), url-prefix("https://") {
            :root, body {
              font-family: "${fonts.sansSerif}", sans-serif !important;
            }
            code, pre, kbd, samp, tt {
              font-family: "${fonts.monospace}", monospace !important;
            }
          }
        '';
      };
    };

    # Stylus extension data — pre-compiled Catppuccin userstyles
    home.file = lib.mkIf (!isFirefox) {
      ".librewolf/default/browser-extension-data/${stylusId}/storage.js" = {
        source = catppuccinUserstylesStorage;
        force = true;
      };
    };
    xdg.configFile = lib.mkIf isFirefox {
      "mozilla/firefox/default/browser-extension-data/${stylusId}/storage.js" = {
        source = catppuccinUserstylesStorage;
        force = true;
      };
    };

  };
}
