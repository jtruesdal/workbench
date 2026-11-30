# drop/ -- files from the chats, for every machine

Patches and scripts a chat hands over (`*.patch`, `*.sh`, ...) go here instead of
each laptop's Downloads, so every laptop, Derecho and Izumi see the same files:

- On whichever laptop downloaded them: `scripts/wb_drop ~/Downloads/<file> ...`
  (copies into drop/, commits, pushes, prints each md5).
- On Derecho or Izumi: `git -C $WB pull --ff-only`, then use `$WB/drop/<file>`.

Chats name files uniquely (`<topic>.vN.<ext>`) and give their md5.  Clean out old
files now and then (`git rm`); git keeps the history.
