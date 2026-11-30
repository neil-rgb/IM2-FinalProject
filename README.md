# IM2-FinalProject

The interface uses React, React Router and TanStack Query, including sign-in, registration and the authenticated dashboard. PHP and MySQL handle authentication and record changes. Existing `.php` URLs open the React app and support direct links and refreshes, including installations in an Apache subfolder.

After changing files in `frontend/`, run `npm install` once and `npm run build` to rebuild `assets/build/`. Serve the project through PHP or XAMPP as usual. The built assets are included so another checkout can run through PHP immediately. `npm run dev` watches frontend files and rebuilds them as you edit. Refresh the PHP-served page to load a rebuilt version.

For a fresh installation, create an empty database named `btrack` in phpMyAdmin and import `database/btrack.sql`. Then create a dedicated MySQL account for the app (do not use `root`) and grant it `SELECT, INSERT, UPDATE, DELETE, EXECUTE` on `btrack.*`. Set `BTRACK_DB_USER` and `BTRACK_DB_PASSWORD` in the web server environment, or create an untracked `config/database.local.php` defining `DB_USER` and `DB_PASSWORD`. The SQL file does not drop the database. It contains sample users; reset their passwords before deployment. Public account registration is disabled; an administrator must provision secretary accounts directly.
