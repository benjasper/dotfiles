-- Written by fx. fx owns this file and its Rex resume rule.
-- Turn it off with the rex_resume_rule setting in fx's settings.json.
rex.set("resume.trust.fx", { command = { "fx", "--resume", rex.match.under("/Users/benjaminjasper/.fx/sessions/v2") } })
rex.set("resume.trust.fx_path", { command = { "/nix/store/wh7jm70y0xw3k34n9hqadnhd82cgbgfs-fx-0.0.19/bin/fx", "--resume", rex.match.under("/Users/benjaminjasper/.fx/sessions/v2") } })
