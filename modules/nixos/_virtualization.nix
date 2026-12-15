# NOTE: Enables virtualization through Virtual Box. This configuration was removed because installing/updating Virtual Box on its own was taking me over over 2 hours, severely slowing my system update.
#
# INFO: `_`-prefixed so import-tree skips it (the old `modules/nixos` exporter
# excluded it the same way, by not listing it).
{
  virtualisation.virtualbox = {
    host = {
      enable = true;
      enableKvm = true;
      addNetworkInterface = false;
    };
  };
}
