#!/usr/bin/env node
// SV-179-D — Bellmire HD broadcaster token device-code re-auth helper.
//
// Mints a NEW user://twitch_token.json with the expanded 8-scope list so
// EventSub subscriptions for channel.poll.* and channel.prediction.* land
// (currently 403 "subscription missing proper authorization" at startup).
//
// SAFETY:
//   - Reads client_id from res://local/twitch.cfg at runtime; never from
//     argv/env. The engine's own OAuth app is Public (its refresh path
//     sends no client_secret at line ~227 of scripts/twitch_eventsub.gd),
//     so no secret is used here either — the Twitch device grant accepts
//     a bare client_id for a public client.
//   - Never prints access_token or refresh_token anywhere, on success or
//     on failure. The user_code IS intentionally shown (it's Mr E's
//     input and times out in ~30 min if unused).
//   - Backs up user://twitch_token.json to twitch_token.json.prev BEFORE
//     overwriting. Writes atomically (tempfile + rename).
//   - Validates the new token via /oauth2/validate and REFUSES to commit
//     if the returned scope list is missing any requested scope.
//   - Hard-fails if Twitch returns no refresh_token (the engine would
//     die at token expiry otherwise; rare, but flag it clearly).
//
// USAGE (on jestai, from the repo root):
//   node tools/twitch_broadcaster_auth/broadcast_auth.cjs
//
// REQUIREMENTS:
//   - Node 18+ (built-in fetch). jestai has 26.x, so no npm install.
//   - res://local/twitch.cfg with [twitch] client_id = <id>.
//   - JestSayin96 signed into Twitch in a browser (any browser works —
//     the browser never hears from this script; Mr E copies the code).
//
// ROLLBACK (if anything looks wrong after a Godot restart):
//   copy user://twitch_token.json.prev over user://twitch_token.json,
//   restart Godot, confirm "subscribed 8 of 14" is back in godot.log.
// -----------------------------------------------------------------------

'use strict';

const fs   = require('node:fs');
const path = require('node:path');
const os   = require('node:os');

const DEVICE_URL   = 'https://id.twitch.tv/oauth2/device';
const TOKEN_URL    = 'https://id.twitch.tv/oauth2/token';
const VALIDATE_URL = 'https://id.twitch.tv/oauth2/validate';

// Exact target scope list.
// SV-180-F-D: channel:read:goals added for community-challenge handlers
// (channel.goal.begin / channel.goal.end subs in twitch_eventsub.gd).
// Total: 8 scopes. Current token carries 5; next re-auth raises it to 8.
const SCOPES = [
    'bits:read',
    'channel:manage:redemptions',
    'channel:read:redemptions',
    'channel:read:subscriptions',
    'moderator:read:followers',
    'channel:read:polls',
    'channel:read:predictions',
    'channel:read:goals',
];

// Resolve the repo root as the parent of tools/twitch_broadcaster_auth/.
const REPO_ROOT = path.resolve(__dirname, '..', '..');
const LOCAL_CFG = path.join(REPO_ROOT, 'local', 'twitch.cfg');

// user:// path on jestai. If anyone ever runs this on another machine the
// $USERPROFILE / Godot path resolves the same way; override only if the
// project name moves.
const USER_DIR = path.join(
    os.homedir(),
    'AppData', 'Roaming', 'Godot', 'app_userdata',
    'Jests HD Medieval Adventure',
);
const TOKEN_FILE = path.join(USER_DIR, 'twitch_token.json');
const PREV_FILE  = path.join(USER_DIR, 'twitch_token.json.prev');

// --- helpers -------------------------------------------------------------

function parseIni(text) {
    const out = {};
    let section = null;
    for (const raw of text.split(/\r?\n/)) {
        const line = raw.replace(/^[;#].*$/, '').trim();
        if (!line) continue;
        let m = line.match(/^\[([^\]]+)\]$/);
        if (m) { section = m[1]; out[section] = {}; continue; }
        m = line.match(/^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*"?(.*?)"?\s*$/);
        if (m && section !== null) out[section][m[1]] = m[2];
    }
    return out;
}

function readClientId() {
    if (!fs.existsSync(LOCAL_CFG)) {
        die(`local/twitch.cfg not found at ${LOCAL_CFG}`);
    }
    const ini = parseIni(fs.readFileSync(LOCAL_CFG, 'utf8'));
    const cid = (ini.twitch || {}).client_id || '';
    if (!cid) die('local/twitch.cfg has no [twitch] client_id');
    return cid;
}

function die(msg) {
    process.stderr.write(`ERROR: ${msg}\n`);
    process.exit(1);
}

function note(msg) { process.stdout.write(`${msg}\n`); }

function sleep(ms) { return new Promise((r) => setTimeout(r, ms)); }

async function post(url, params) {
    const body = new URLSearchParams(params).toString();
    const r = await fetch(url, {
        method : 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body,
    });
    const text = await r.text();
    let json; try { json = JSON.parse(text); } catch (_) { json = null; }
    return { status: r.status, body: text, json };
}

async function getValidate(accessToken) {
    const r = await fetch(VALIDATE_URL, {
        method : 'GET',
        headers: { Authorization: `OAuth ${accessToken}` },
    });
    const text = await r.text();
    let json; try { json = JSON.parse(text); } catch (_) { json = null; }
    return { status: r.status, body: text, json };
}

function writeAtomic(target, content) {
    const tmp = target + '.tmp';
    fs.writeFileSync(tmp, content, { encoding: 'utf8' });
    fs.renameSync(tmp, target);
}

// --- main ----------------------------------------------------------------

(async () => {
    note('SV-179-D : Bellmire broadcaster token re-auth helper');
    note('----');

    if (!fs.existsSync(USER_DIR)) die(`user:// not found: ${USER_DIR}`);
    const client_id = readClientId();
    note(`client_id resolved from local/twitch.cfg (starts ${client_id.slice(0, 4)}..., total len ${client_id.length})`);
    note(`user:// = ${USER_DIR}`);
    note(`target scopes (${SCOPES.length}): ${SCOPES.join(' ')}`);
    note('');
    note('Requesting a device code...');

    const scopeStr = SCOPES.join(' ');
    const dc = await post(DEVICE_URL, { client_id, scopes: scopeStr });
    if (dc.status !== 200 || !dc.json || !dc.json.device_code || !dc.json.user_code) {
        die(`device-code request failed: HTTP ${dc.status} ${dc.body}`);
    }
    const { device_code, user_code, verification_uri } = dc.json;
    const expires_in = Number(dc.json.expires_in) || 1800;
    const pollEvery  = Math.max(1, Number(dc.json.interval) || 5);

    note('');
    note('==================================================================');
    note('  1. Sign in to Twitch as JestSayin96 in any browser.');
    note(`  2. Open this URL:   ${verification_uri}`);
    note(`  3. Enter this code: ${user_code}`);
    note('  4. Approve ALL 8 scopes you see on screen.');
    note('==================================================================');
    note(`  (code expires in ${expires_in}s; polling every ${pollEvery}s)`);
    note('');
    process.stdout.write('waiting for approval ');

    const until = Date.now() + expires_in * 1000;
    let token = null;

    while (Date.now() < until) {
        await sleep(pollEvery * 1000);
        const t = await post(TOKEN_URL, {
            client_id,
            device_code,
            grant_type: 'urn:ietf:params:oauth:grant-type:device_code',
        });
        if (t.status === 200 && t.json && t.json.access_token) {
            token = t.json; // {access_token, refresh_token, expires_in, scope, token_type}
            break;
        }
        const err  = (t.json && (t.json.message || t.json.error)) || '';
        const lerr = String(err).toLowerCase();
        if (lerr.includes('authorization_pending') || lerr.includes('pending')) {
            process.stdout.write('.');
            continue;
        }
        if (lerr.includes('slow_down')) {
            process.stdout.write('~');
            await sleep(pollEvery * 1000);
            continue;
        }
        if (lerr.includes('expired')) {
            note('');
            die('device code expired before approval; rerun the helper');
        }
        if (lerr.includes('access_denied') || lerr.includes('denied')) {
            note('');
            die('user denied the request; nothing changed');
        }
        note('');
        die(`unexpected token-poll response: HTTP ${t.status} ${t.body}`);
    }
    note('');

    if (!token) die('device code timed out before approval; nothing changed');
    if (!token.refresh_token) {
        die('Twitch returned no refresh_token.\n  The engine will die at access-token expiry (~4h).\n  Do NOT proceed; ask SV to switch to the authorization-code flow instead.');
    }

    note('token minted; validating...');
    const v = await getValidate(token.access_token);
    if (v.status !== 200 || !v.json) {
        die(`validate failed: HTTP ${v.status} ${v.body}`);
    }
    const gotScopes = Array.isArray(v.json.scopes) ? v.json.scopes : [];
    const missing   = SCOPES.filter((s) => !gotScopes.includes(s));
    if (missing.length) {
        die(`validate OK but scopes missing: ${missing.join(', ')}`);
    }
    const extraneous = gotScopes.filter((s) => !SCOPES.includes(s));
    note(`validate OK: login=${v.json.login} user_id=${v.json.user_id} scope_count=${gotScopes.length} expires_in=${Number(v.json.expires_in) || 0}s`);
    if (extraneous.length) {
        note(`note: token carries ${extraneous.length} extra scope(s) Twitch granted: ${extraneous.join(', ')}`);
    }

    // Shape the on-disk JSON to match the engine's existing schema EXACTLY.
    // Reference (read from the current file via PowerShell at SV-180):
    //   access_token : string
    //   expires_in   : number (Decimal in powershell)
    //   obtained_at  : number
    //   refresh_token: string
    //   scope        : array of strings
    //   token_type   : string ("bearer")
    const obtained_at = Math.floor(Date.now() / 1000);
    const outObj = {
        access_token : token.access_token,
        refresh_token: token.refresh_token,
        expires_in   : Number(token.expires_in) || Number(v.json.expires_in) || 0,
        obtained_at  ,
        scope        : SCOPES.slice(),
        token_type   : String(token.token_type || 'bearer'),
    };

    if (fs.existsSync(TOKEN_FILE)) {
        fs.copyFileSync(TOKEN_FILE, PREV_FILE);
        note(`backed up previous token to  ${PREV_FILE}`);
    } else {
        note('no previous token to back up');
    }

    writeAtomic(TOKEN_FILE, JSON.stringify(outObj));
    note(`wrote new token to            ${TOKEN_FILE}`);
    note('');
    note('DONE. Next steps:');
    note('  (a) close and restart Godot.');
    note('  (b) watch godot.log for "TWITCH_EVENTSUB subscribed N of 14".');
    note('      N should now be 10 or 12 (polls + predictions subscribing).');
    note('      Hype train stays failed — that is Partner-only, not scopes.');
    note('  (c) if anything looks wrong, roll back:');
    note('      copy twitch_token.json.prev over twitch_token.json and');
    note('      restart Godot. The 8/14 state will be restored.');
})().catch((e) => die(String((e && e.stack) || e)));
