# INFO: One-shot `at` scheduler for the mail send-later workflow
# (`,l` in neomutt compose -> home/abreu/_neomutt.nix mail-schedule). No
# periodic work: atd wakes only for queued jobs, and a job scheduled while
# the laptop is suspended fires late, not lost, on resume.
{
  ...
}: {
  services.atd.enable = true;
}
