# Local changes (mail-hel01)

Preserved 2026-11-05 from the live Postal deployment on mail-hel01.

- Base: upstream `postalserver/postal` tag `3.3.7` (`d038eaa`), byte-identical
  to the running `ghcr.io/postalserver/postal:3.3.7` image (hash-verified).
- In production these files are bind-mounted read-only into the worker
  container from `/opt/postal/config/` (see `docker-compose.yml` there).
  Web and SMTP containers do not receive the overrides.
- Full local bundle (compose, config incl. secrets, patch notes/scripts)
  is backed up on the server at
  `/root/backups/postal-local-changes-20261105.tar.gz` — never commit that
  bundle or `postal.yml`/keys to GitHub.

## Files changed vs 3.3.7

- `app/lib/message_dequeuer/outgoing_message_processor.rb`
- `app/models/concerns/has_locking.rb`
- `app/models/queued_message.rb`
- `app/senders/smtp_sender.rb` (largest diff)
- `lib/postal/config_schema.rb` (platform DKIM config additions)
- `lib/postal/message_db/message.rb`

Patch provenance: `/root/custom_patches_postal.txt` and `/root/patches/`
on mail-hel01.
