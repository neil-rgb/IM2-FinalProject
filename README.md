# IM2-FinalProject

The interface uses React, React Router and TanStack Query, including sign-in, registration and the authenticated dashboard. PHP and MySQL handle authentication and record changes. Existing `.php` URLs open the React app and support direct links and refreshes, including installations in an Apache subfolder.

After changing files in `frontend/`, run `npm install` once and `npm run build` to rebuild `assets/build/`. Serve the project through PHP or XAMPP as usual. The built assets are included so another checkout can run through PHP immediately. `npm run dev` watches frontend files and rebuilds them as you edit. Refresh the PHP-served page to load a rebuilt version.

For a fresh installation, create an empty database named `btrack` in phpMyAdmin, select it, and import `database/btrack.sql`. The file includes the current test records and user accounts. Back up any existing database before replacing it; importing into an existing populated database may fail.
