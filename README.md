# Chronicles of Naru

The group's official vault of Naru's greatest verbal accidents. It has an animated Naru face you can make laugh or cry (with sound), a vault of gem cards with laugh votes (Pebble → Diamond), a world map pinning where each line was said, a "best gem ever" vote with write-ins, two quizzes, a Naru-ify text generator, and an Add form. Nobody needs to log in.

It costs $0. The site is static and hosted on **GitHub Pages**. Shared data lives on the **Supabase** free tier.

## Files
- `index.html` – the whole site
- `config.js` – your Supabase URL and public key go here (empty = demo mode)
- `supabase/setup.sql` – sets up the database: tables, safety rules, laughs, the best-gem vote, admin delete, and loads the original 23 gems

## Turning on the shared vault (one time, about 5 minutes)
1. Create a free account at https://supabase.com and a **New project**. Any name and region work; save the DB password somewhere.
2. Open **SQL Editor → New query** and paste in all of `supabase/setup.sql`. **Change the passcode on its last line**, then click **Run**.
3. Open **Project Settings → API** (or **Connect**). Copy the **Project URL** and the **publishable / anon public** key. Never use the secret or service_role key.
4. Put both into `config.js` and commit. GitHub Pages redeploys in about a minute.

## Admin
Click **Admin** in the footer and enter your passcode. Delete buttons appear on every card. The passcode is checked by the database, so nobody can delete gems without it.

## Note on Supabase free tier
Free projects pause after about a week with no activity. If the site says the vault can't be reached, log in to Supabase and click **Restore project**.
