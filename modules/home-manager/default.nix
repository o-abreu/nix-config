{ inputs, ... }:
let
  tree = inputs.import-tree;
in
{
  cheatsheet = tree [ ./cheatsheet ];
  librewolf-extensions = tree [ ./librewolf-extensions ];
  speech-dispatcher = tree [ ./speech-dispatcher ];
  mutability = tree [ ./mutability ];
  opencode = tree [ ./opencode ];
  ortie = tree [ ./ortie ];
  presenterm = tree [ ./presenterm ];
  ssh-agent = tree [ ./ssh-agent ];
  stylix = tree [ ./stylix ];
  wezterm-override = tree [ ./wezterm-override ];
  wfrc = tree [ ./wfrc ];
  zotero = tree [ ./zotero ];
}
