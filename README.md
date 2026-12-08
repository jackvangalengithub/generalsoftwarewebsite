# General Software website

A static one-page site for General Software. It shows the product tiles (Lifefolio, Beeptown) and contact details. There is no build step.

```
site/
  index.html   # content (contact details near the bottom)
  styles.css   # styling, light + dark mode
deploy.sh      # rsync-over-SSH deploy to TransIP
```

## Preview locally

```sh
python3 -m http.server -d site 8000
# open http://localhost:8000
```

## Edit contact details

Open `site/index.html` and edit the **CONTACT DETAILS** block (email, phone, address, KvK).

## Deploy to TransIP

1. In the TransIP control panel, enable **SSH** for your web hosting package and add your public SSH key.
2. `cp .env.deploy.example .env.deploy`, then fill in your user, host and web root (usually `www`, relative to the SSH home dir).
3. Preview the changes: `./deploy.sh --dry-run`
4. Deploy: `./deploy.sh`

The deploy uses `rsync --delete`, so the remote web root will mirror `site/` exactly.
