# DokuWiki to Wiki.js Migration Plan

## Approach

Deploy Wiki.js alongside DokuWiki and cut over only after migration and integration checks pass. Avoid replacing DokuWiki in place; keep the original service available for rollback.

## Repository-specific dependencies

- `ansible/roles/dokuwiki/tasks/main.yml` mounts wiki data at `/srv/dokuwiki/config/dokuwiki` and configures the `wiki.hal9k.dk` proxy host.
- The QR redirect container watches DokuWiki's `data/pages` directory and builds links from those files. That integration will break when pages move into Wiki.js's database.

## Access

The drillpress host can be reached via SSH to root@drillpress.hal9k.dk. You are not allowed to modify anything on the host or its containers.

## Migration steps

1. **Retrieve source**
   - Fetch DokuWiki contents, including all history, attachments, etc.

2. **Deploy Wiki.js alongside DokuWiki** (DONE)
   - Add a separate Ansible role for Wiki.js 3, PostgreSQL, persistent storage, and database backups.
   - Put Wiki.js behind the existing nginx proxy at `wiki-js.hal9k.dk`.
   - Keep PostgreSQL on a private Docker network and back it up with `pg_dump`; exclude its live data directory from file-level backups.
   - Slack OAuth credentials are mapped from Ansible Vault into host vars. Configure the provider through Wiki.js's admin UI rather than passing unused secrets as container environment variables.
   - Leave DokuWiki and its data untouched during setup.

3. **Implement conversion script**
   - History of pages must be preserved.
   - ACLs can be ignored: There is only a limited subset of pages that need protection, and it is probably easiest to do that manually after the conversion.

4. **Replace or adapt the QR integration**
   - The existing integration depends on DokuWiki's on-disk page files.
   - Change it to use a supported Wiki.js interface or another maintained source.
   - Verify generated QR links still resolve after migration.

5. **Cut over with rollback available**
   - Freeze DokuWiki edits and take a final backup.
   - Import the final changes and switch the proxy to Wiki.js.
   - Keep DokuWiki available read-only until users confirm content and integrations work.
   - Retire DokuWiki only after acceptance.

## Checklist

# Recreate DB

docker stop wikijs3
docker exec -it wikijs3-db psql -U wikijs -d postgres

At the psql prompt, substitute the same database name and user configured for Wiki.js:

DROP DATABASE "wikijs";
CREATE DATABASE "wikijs" OWNER "wikijs";

Then exit psql and restart Wiki.js:

docker start wikijs3

# Make DokuWiki R/O

cd /srv/dokuwiki/config/dokuwiki/data/pages
chmod -R -w

# Configure wikijs

1. Group "Users": Rules -> Default Rule:

    Read Pages
    Write Pages
    Manage Pages
    View Page Source
    View Page History
    View Assets
    Upload Assets
    Manage Assets
    Read Comments
    Write Comments
    Submit Feedback
    Read Glossary
    Read Live Notes

2. Create group "Sommerhack"
3. Admin -> Security -> Max Upload Size = 64 MB
4. Restart docker container
5. Create tokens
6. Run import script
7. Configure Slack auth (OICD)
8. Fixups:
   - https://wiki-js.hal9k.dk/start: login button
