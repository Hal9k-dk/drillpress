# DokuWiki to Wiki.js Migration Plan

## Approach

Deploy Wiki.js alongside DokuWiki and cut over only after migration and integration checks pass. Avoid replacing DokuWiki in place; keep the original service available for rollback.

## Repository-specific dependencies

- `ansible/roles/dokuwiki/tasks/main.yml` mounts wiki data at `/srv/dokuwiki/config/dokuwiki` and configures the `wiki.hal9k.dk` proxy host.
- The QR redirect container watches DokuWiki's `data/pages` directory and builds links from those files. That integration will break when pages move into Wiki.js's database.
- Backups currently cover `/srv/dokuwiki`.
- The role configures an OAuth/Slack redirect URI and includes DokuWiki-specific PHP, log-rotation, and log-pruning tasks. Review these rather than carrying them over unchanged.

## Migration steps

1. **Inventory and protect the source**
   - Record pages, media, namespaces, ACLs, users, plugins, and important URLs.
   - Take and verify a backup before migration.
   - Decide whether revision history and existing accounts must be preserved; they may need separate handling.

2. **Deploy Wiki.js alongside DokuWiki**
   - Add a separate Ansible role for Wiki.js, PostgreSQL, persistent storage, and database backups.
   - Put Wiki.js behind the existing nginx proxy at `wiki-js.hal9k.dk`.
   - Keep PostgreSQL on a private Docker network and back it up with `pg_dump`; exclude its live data directory from file-level backups.
   - Slack OAuth credentials are mapped from Ansible Vault into host vars. Configure the provider through Wiki.js's admin UI rather than passing unused secrets as container environment variables.
   - Leave DokuWiki and its data untouched during setup.

3. **Test content migration**
   - Export and import a representative sample.
   - Check page paths, links, media, permissions, and authentication.
   - Do not assume DokuWiki history, ACLs, or OAuth configuration transfer automatically.

4. **Replace or adapt the QR integration**
   - The existing integration depends on DokuWiki's on-disk page files.
   - Change it to use a supported Wiki.js interface or another maintained source.
   - Verify generated QR links still resolve after migration.

5. **Cut over with rollback available**
   - Freeze DokuWiki edits and take a final backup.
   - Import the final changes and switch the proxy to Wiki.js.
   - Keep DokuWiki available read-only until users confirm content and integrations work.
   - Retire DokuWiki only after acceptance.

## Early decision

Decide how much revision history and access-control behavior needs to carry over. That determines whether this is a page-and-media migration or a more involved conversion.
