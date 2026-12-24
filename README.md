# EnablerMinds Keycloak Login Theme (`replenixai`)

This guide covers how to deploy the `replenixai` custom login theme to a Keycloak instance
that is already running in Docker but was not originally configured with theme support.

---

## Theme File Structure

```
replenixai/                     ← theme name = folder name ("replenixai")
└── login/
    ├── theme.properties        ← parent theme + stylesheets
    ├── template.ftl            ← shared layout used by EVERY login page (card, logo, language picker, alerts)
    ├── login.ftl               ← username/password page
    ├── login-oauth-grant.ftl   ← consent page ("Grant access to …")
    └── resources/
        ├── css/
        │   └── em-theme.css    ← all styling (must not be named login.css – see below)
        └── img/
            ├── logo.svg
            └── bg-pattern-em.png
```

Every other Keycloak page (forgot password, OTP, update password, info, error, page expired,
logout confirm, …) uses Keycloak's stock markup inside our `template.ftl`, styled by `em-theme.css`.
To fully customise one of them, copy it from Keycloak's `theme/base/login/` into `replenixai/login/`.

> **Why `em-theme.css` and not `login.css`?** The parent theme loads `css/login.css`. A file at the
> same path in our theme *replaces* the parent's, which is what made the language list stick open
> and left the consent page unstyled.

---

## Option A — Mount via Docker Volume (Recommended)

This is the cleanest approach. It mounts the `themes/` folder from your host machine
into the container, so any edits are picked up immediately without rebuilding.

### 1. Copy the theme folder to your server

```bash
scp -r ./replenixai user@your-server:/opt/keycloak-deploy/themes/replenixai
```

Or clone/pull your repository on the server if the theme is version-controlled.

### 2. Update your `docker-compose.yml`

Add a volume mount under the `keycloak` service:

```yaml
services:
  keycloak:
    image: quay.io/keycloak/keycloak:26.1.4
    volumes:
      - ./themes/replenixai:/opt/keycloak/themes/replenixai   # ← add this line
    # ... rest of your existing config
```

### 3. Recreate the container

```bash
docker compose up -d keycloak
```

> Keycloak automatically discovers any theme folder placed in `/opt/keycloak/themes/`.
> No build step or restart flag is required.

---

## Option B — Copy Files Directly into a Running Container

Use this if you cannot modify the `docker-compose.yml` or need a quick one-off deployment.

### 1. Copy the theme folder into the running container

```bash
docker cp ./replenixai <container_name>:/opt/keycloak/themes/replenixai
```

Replace `<container_name>` with your actual container name (check with `docker ps`).

### 2. Verify the files landed correctly

```bash
docker exec <container_name> ls /opt/keycloak/themes/replenixai/login/
```

Expected output:
```
login-oauth-grant.ftl  login.ftl  resources  template.ftl  theme.properties
```

> **Note:** No restart is needed if Keycloak is running in `start-dev` mode (theme cache is
> disabled by default). If running in production mode (`start`), you must restart the
> container after copying — see the Production Mode section below.

---

## Option C — Bake the Theme into a Custom Docker Image

Use this for fully self-contained deployments where you don't want host-mounted volumes.

### 1. Create a `Dockerfile` in this repo's root

```dockerfile
FROM quay.io/keycloak/keycloak:26.1.4

COPY replenixai /opt/keycloak/themes/replenixai
```

### 2. Build and tag the image

```bash
docker build -t replenix-keycloak:latest .
```

### 3. Use it in your `docker-compose.yml`

```yaml
services:
  keycloak:
    image: replenix-keycloak:latest
    # ... rest of your existing config
```

### 4. Redeploy

```bash
docker compose up -d keycloak
```

---

## Activating the Theme on a Realm

After the theme files are in place, you must tell Keycloak which realm should use it.

### Via Admin Console (Manual)

1. Open **http://your-server:8080**
2. Log in as admin
3. Select your realm from the top-left dropdown
4. Go to **Realm Settings → Themes**
5. Set **Login Theme** to `replenixai`
6. Click **Save**

### Via Keycloak Admin CLI (Scripted)

```bash
# Authenticate
docker exec <container_name> /opt/keycloak/bin/kcadm.sh config credentials \
  --server http://localhost:8080 \
  --realm master \
  --user admin \
  --password <admin_password>

# Apply to the master realm (replace 'master' with your realm name)
docker exec <container_name> /opt/keycloak/bin/kcadm.sh update realms/master \
  -s loginTheme=replenixai
```

> **Windows users:** prefix `docker exec` commands with `MSYS_NO_PATHCONV=1` to prevent
> Git Bash from converting the `/opt/keycloak/...` path to a Windows path.

---

## Production Mode Considerations

If the target Keycloak runs in **production mode** (`start` instead of `start-dev`),
theme caching is enabled by default. You have two options:

### Option 1 — Disable theme cache (development/staging only)

Add these environment variables to your `docker-compose.yml`:

```yaml
environment:
  KC_SPI_THEME_CACHE_THEMES: "false"
  KC_SPI_THEME_CACHE_TEMPLATES: "false"
```

### Option 2 — Rebuild Keycloak's optimized image (production)

Keycloak recommends running a `build` step for production to bake in configuration:

```bash
# Inside your Dockerfile or as a build step:
docker run --rm \
  -v ./replenixai:/opt/keycloak/themes/replenixai \
  quay.io/keycloak/keycloak:26.1.4 build

# Then start with:
docker run ... quay.io/keycloak/keycloak:26.1.4 start
```

---

## Verifying the Theme is Active

```bash
# Should show "replenixai"
docker exec <container_name> /opt/keycloak/bin/kcadm.sh get realms/master --fields loginTheme
```

Or open the login page directly in your browser:

```
http://your-server:8080/realms/<realm-name>/protocol/openid-connect/auth?client_id=account&response_type=code&redirect_uri=http%3A%2F%2Fyour-server%3A8080%2Frealms%2F<realm-name>%2Faccount%2F
```

You should see the EnablerMinds branded login page with the dark background and logo.

---

## Dynamic Branding per Client (Option 2)

The theme supports per-client branding driven entirely by **Keycloak client attributes** —
no code changes needed when onboarding a new client.

### How it works

`template.ftl` reads 4 attributes from the client and falls back to EnablerMinds defaults if
any are missing or empty. Because it is the shared layout, the branding applies to every page
(login, consent, forgot password, errors, …):

```freemarker
<#assign brandName  = brandAttr('brand.name',         'EnablerMinds')>
<#assign brandColor = brandAttr('brand.primaryColor', 'rgb(253, 98, 98)')>
<#assign brandSub   = brandAttr('brand.subtitle',     '')>
<#assign brandLogo  = brandAttr('brand.logoUrl',      url.resourcesPath + '/img/logo.svg')>
```

A client colour also recolors the background pattern and the default logo. A logo set with
`brand.logoUrl` is shown unchanged.

`brand.primaryColor` must be a hex (`#3B82F6`) or `rgb()`/`rgba()` value; anything else is
ignored and the default color is used.

The color is injected as a CSS variable so every accent (input focus border, icons,
button) updates automatically:

```html
<style>
  :root {
    --primary:       ${brandColor};
    --primary-hover: color-mix(in srgb, ${brandColor} 85%, #000);
  }
</style>
```

### Supported attributes

| Attribute | Description | Example |
|---|---|---|
| `brand.name` | Display name shown as the heading | `AcmeCorp` |
| `brand.primaryColor` | Hex color for button, icons, input focus | `#3B82F6` |
| `brand.subtitle` | Tagline shown below the heading on the login page | `Powering enterprise solutions` |
| `brand.logoUrl` | Full URL to an external logo image | `https://cdn.acme.com/logo.svg` |

> `brand.logoUrl` is optional. If omitted, the default EnablerMinds SVG logo is used.

---

## Managing Client Attributes via REST API

Keycloak 26's Admin Console does not expose a generic key/value editor for custom client
attributes. Use the REST API instead.

### Step 1 — Get an admin token

Run this once per session (token expires after a few minutes):

```bash
TOKEN=$(curl -s -X POST "http://<host>:8080/realms/master/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=admin&password=<admin_password>&grant_type=password&client_id=admin-cli" \
  | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4)
```

### Step 2 — Find the client's internal ID

```bash
curl -s "http://<host>:8080/admin/realms/master/clients" \
  -H "Authorization: Bearer $TOKEN" \
  | grep -o '"id":"[^"]*","clientId":"[^"]*"'
```

Note the `id` value for your target client — it is a UUID like `9d6d680e-b1ae-4c2b-82a6-7c22772c05e5`.

### Step 3 — Set brand attributes

```bash
curl -s -X PUT "http://<host>:8080/admin/realms/master/clients/<client-uuid>" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "attributes": {
      "brand.name":         "AcmeCorp",
      "brand.primaryColor": "#3B82F6",
      "brand.subtitle":     "Powering enterprise solutions"
    }
  }'
```

### Step 4 — Read attributes to verify

```bash
curl -s "http://<host>:8080/admin/realms/master/clients/<client-uuid>" \
  -H "Authorization: Bearer $TOKEN" \
  | grep -o '"brand[^}]*}'
```

Expected output:
```
"brand.name":"AcmeCorp","brand.primaryColor":"#3B82F6","brand.subtitle":"Powering enterprise solutions"
```

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Language list always open / pages unstyled | A file named `css/login.css` in our theme shadows the parent's | Keep our stylesheet named `em-theme.css` |
| Theme not listed in Admin Console | Files not in `/opt/keycloak/themes/` | Verify with `docker exec <c> ls /opt/keycloak/themes/` |
| Default Keycloak UI still shows | Realm theme not set to `replenixai` | Run the `kcadm.sh update` command above |
| CSS loads but old HTML renders | Cached template from a previous deploy | Restart the container or disable theme cache |
| Blank page / FreeMarker error | Template syntax error in a `.ftl` file | Check logs with `docker compose logs -f keycloak` |
| JS `${variable}` crashes the page | FreeMarker parses `${}` inside `<script>` | Wrap the script body with `<#noparse>...</#noparse>` |
| Brand attributes not showing | `client.attributes` key typo | Keys are case-sensitive: use `brand.name` not `Brand.Name` |
| `invalid_redirect_uri` error | Redirect URI not in client's allowed list | Add the URI via REST API — see Step 3 above |
| Path conversion error on Windows | Git Bash rewrites `/opt/...` paths | Prefix command with `MSYS_NO_PATHCONV=1` |
