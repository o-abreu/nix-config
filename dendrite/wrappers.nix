# INFO: Bound once for every top-level module; consumers inside the
#       home-manager eval receive it through the `dendrite.home` aggregate
#       (`_module.args.wrappers`), so wfrc and speech-dispatcher keep their
#       `wrappers ?` module argument.
{
  inputs,
  ...
}: {
  dendrite.home = {
    _module.args.wrappers = inputs.wrappers.lib;
  };
}
