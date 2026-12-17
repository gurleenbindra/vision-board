# 2027 Vision Board: deploy steps

1. **Supabase**: create a new project, then Authentication > Sign In / Providers > enable **Allow anonymous sign-ins**. Open SQL Editor, paste and run `schema.sql`.
2. **Keys**: Project Settings > API. Copy the Project URL and the `anon` public key into `config.js`.
3. **Netlify**: drag the whole `vision-board` folder onto app.netlify.com/drop (or connect a repo). No build step.
4. Open the site, create a board, share the code (or click the code chip to copy an invite link `?code=XXXXX`).

Leave `config.js` empty to try it in demo mode (data stays in your browser).

Notes
- Anonymous posts store `author_name = NULL`, with no user ID or IP.
- Reactions are stored in the database with a silent anonymous sign-in id (`voter_id`). A unique constraint allows one reaction per person per answer, and clicking again removes it. Counts update live on every screen. The voter id lives only on reactions, never on posts, so anonymous posts stay unlinkable. Someone who clears their browser data gets a new anonymous id; stopping that needs real sign-in.
- Posts and boards are insert-only; people can only remove their own reactions. Nobody can edit or delete posts through the anon key, so you delete rows from the Supabase dashboard if needed.
