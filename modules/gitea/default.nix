{ lib, pkgs, config, ... }:
with lib;
let cfg = config.awallau.gitea;
in
{

  options.awallau.gitea = {

    enable = mkEnableOption "activate gitea";

  };

  config = mkIf cfg.enable {


    services.gitea = {
      enable = true;
      # ponytail: backport of go-gitea/gitea#40676 (in 28.5.0): the render endpoint fed the
      # LFS pointer instead of the file to the 3D viewer, so LFS-tracked 3mf/stl failed with
      # "Cannot find relationship file `rels`". Stops applying once nixpkgs has 28.5.0.
      package = pkgs.gitea.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ lib.optional (lib.versionOlder old.version "28.5.0") (pkgs.fetchpatch {
          url = "https://github.com/go-gitea/gitea/commit/c3944c32a1e39b9d2b67d346b153eff279979632.patch";
          hash = "sha256-NGvnsm6by72RzCZ8fHYWoGliFX+bC4/5O6Vlab2L3b0=";
        });
      });
      appName = "Git";
      database = {
        type = "postgres";
        name = "git"; # Default is gitea but i also changed the system user
        user = "git";
      };
      
      lfs.enable = true;
      user = "git";
      mailerPasswordFile = "/var/lib/gitea/gitea-mailer-password";

      settings = {
        server = {
          ROOT_URL = "https://git.alexanderwallau.de";
          HTTP_ADDR = "127.0.0.1";
          HTTP_PORT = 3000;
          SSH_PORT = 22;
        };
        mailer = {
          # TODO switch to mail.alexanderwallau.de
          ENABLED = true;
          FROM = "git@alexanderwallau.de";
          USER = "git@alexanderwallau.de";
          SMTP_ADDR = "mxe830.netcup.net";
          PORT = 465;
        };

        oauth2_client = {
          ACCOUNT_LINKING = "login";
          USERNAME = "preferred_username";
        };
        service = {
          DISABLE_REGISTRATION = true;
          # SSO Thingies
          ENABLE_PASSWORD_SIGNIN_FORM = false;
          ENABLE_BASIC_AUTHENTICATION = false;
        };
        session = {
          COOKIE_SECURE = true;
        };
        # The 3D viewer (3mf, stl, step, ...) is built in, but only renders files up to
        # this size (default 8 MiB); slicer 3mf files are often bigger.
        # The file is inlined into the viewer page, so don't go much higher.
        ui = {
          MAX_DISPLAY_FILE_SIZE = 32 * 1024 * 1024;
        };
        "repository" = {
          ENABLE_PUSH_CREATE_USER = true;
          ENABLE_PUSH_CREATE_ORG = true;
        };
        "repository.upload" = {
          FILE_MAX_SIZE = "50";
          MAX_FILES = "20";
        };
        "git.timeout" = {
          DEFAUlT = "3600";
          MIGRATE = "600";
          MIRROR = "300";
          CLONE = "300";
          PULL = "300";
          GC = "60";
        };
        "service.explore" = {
          REQUIRE_SIGNIN_VIEW = true;
          DISABLE_USERS_PAGE = true;
        };
        other = {
          SHOW_FOOTER_BRANDING = false;
          SHOW_FOOTER_VERSION = true;
          SHOW_FOOTER_TEMPLATE_LOAD_TIME = true;
        };
        "markup.latex" =
          let
            # have to check if that makes it better
            # https://github.com/go-gitea/gitea/issues/17635
            template-config = builtins.toFile "basic.html" (
              ''
                $for(include-before)$
                $include-before$
                $endfor$
                $if(title)$
                $title$
                $if(subtitle)$
                $subtitle$
                $endif$
                $for(author)$
                $author$
                $endfor$
                $if(date)$
                $date$
                $endif$
                $endif$
                $if(toc)$
                $idprefix$TOC
                $if(toc-title)$
                $toc-title$
                $endif$
                $table-of-contents$
                $endif$
                $body$
                $for(include-after)$
                $include-after$
                $endfor$
              ''
            );
          in
          {
            ENABLED = true;
            FILE_EXTENSIONS = ".tex,.latex";
            # Using TexLive Full here may be complete overkill but the server has the storage space and this ensures no "couldnt because the package was missing" errors
            RENDER_COMMAND = "timeout 30s ${pkgs.pandoc}/bin/pandoc --pdf-engine=${pkgs.texliveFull}/bin/pdflatex -f latex -t html --embed-resources --standalone --template ${template-config}";
          };
      };

    };
    services.nginx = {
      enable = true;
      recommendedOptimisation = true;
      recommendedTlsSettings = true;
      recommendedProxySettings = true;
      virtualHosts = {
        "git.alexanderwallau.de" = {
          forceSSL = true;
          enableACME = true;
          locations."/" = {
            proxyPass = "http://127.0.0.1:3000";
            extraConfig = ''
              client_max_body_size 256M;
            '';
          };
          locations."= /robots.txt".alias = ./robots.txt;
        };
      };
    };

    users.users = {
      git = {
        description = "Gitea Service";
        home = "/var/lib/gitea";
        useDefaultShell = true;
        group = "gitea";
        isSystemUser = true;
      };
    };

    users.groups.git = { };


  };
}

