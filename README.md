# IM2-FinalProject

The interface uses React, React Router and TanStack Query for sign-in and the authenticated dashboard. PHP and MySQL handle authentication and record changes. Existing `.php` URLs open the React app and support direct links and refreshes, including installations in an Apache subfolder.

After changing files in `frontend/`, run `npm install` once and `npm run build` to rebuild `assets/build/`. Serve the project through PHP or XAMPP as usual. The built assets are included so another checkout can run through PHP immediately. `npm run dev` watches frontend files and rebuilds them as you edit. Refresh the PHP-served page to load a rebuilt version.

For a fresh installation, create an empty database named `btrack` in phpMyAdmin and import `database/btrack.sql`. Then create a dedicated MySQL account for the app (do not use `root`) and grant it `SELECT, INSERT, UPDATE, DELETE, EXECUTE` on `btrack.*`. Set `BTRACK_DB_USER` and `BTRACK_DB_PASSWORD` in the web server environment, or create an untracked `config/database.local.php` defining `DB_USER` and `DB_PASSWORD`. The SQL file does not drop the database. It contains sample users; reset their passwords before deployment. Public account registration is disabled; an administrator must provision secretary accounts directly.

List view browses physical storage: Cabinet → Drawer → Folder → Documents. Each cabinet has exactly three drawers, each drawer supports Folder 001 to Folder 010, and each folder holds at most ten documents from the same committee. Folder covers show their folder number, and the document table inside shows tracking numbers, titles, statuses and recorded dates. The board keeps its existing document cards. SQL triggers validate new document assignments and moves while locking the selected storage row. Configured storage paths cannot be renamed or deleted; additional numbered folders can be inserted in an existing cabinet and drawer. The database still uses the same six tables.

For an existing installation, pull the update and run `database/update-storage.php` with a MySQL account allowed to create routines and triggers. This applies only `database/migrations/20261202_storage_limits.sql`; it does not import sample records or reset accounts. The runner uses the website's database host, port, and database name. It stops with a location ID if an existing folder exceeds ten documents or mixes committees (including assigned and unassigned documents). Correct those assignments before rerunning. Folders containing only unassigned documents remain valid until a committee is assigned. Missing second or third drawers are added with one starter folder each. The command is safe to rerun.

In Git Bash, from the project folder in XAMPP's `htdocs` (start MySQL first):

```bash
git pull --ff-only && "$(cd ../.. && pwd)/php/php.exe" database/update-storage.php --user=root
```

If the local MySQL root account has a password, append `--password` to be prompted. If the database runs on a different port, append `--port=3307` with the actual port. This command does not change the website's configured database account.
