# NaruGems

The group's official vault of Naru's greatest verbal accidents. You can browse gems, decode what he meant, laugh-vote gems up the rarity ladder (Pebble → Quartz → Ruby → Sapphire → Diamond), play the "What did he mean?" quiz, Naru-ify any sentence, and add new gems. Nobody needs to log in.

It costs $0. The site is static and hosted on **GitHub Pages**. Shared data lives on the **Supabase** free tier.

## Files
- `index.html` – the whole site
- `config.js` – your Supabase URL and public key go here (empty = demo mode)
- `supabase/setup.sql` – sets up the database: tables, safety rules, laugh voting, admin delete

## Turning on the shared vault (one time, about 5 minutes)
1. Create a free account at https://supabase.com and a **New project**. Any name and region work; save the DB password somewhere.
2. Open **SQL Editor → New query** and paste in all of `supabase/setup.sql`. **Change the passcode on its last line**, then click **Run**.
3. Open **Project Settings → API** (or **Connect**). Copy the **Project URL** and the **publishable / anon public** key. Never use the secret or service_role key.
4. Put both into `config.js` and commit. GitHub Pages redeploys in about a minute.

## Admin
Click **Admin** in the footer and enter your passcode. Delete buttons appear on every card. The passcode is checked by the database, so nobody can delete gems without it.

## Note on Supabase free tier
Free projects pause after about a week with no activity. If the site says the vault can't be reached, log in to Supabase and click **Restore project**.
