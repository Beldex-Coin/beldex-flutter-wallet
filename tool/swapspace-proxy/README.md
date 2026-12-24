# SwapSpace proxy

Keeps the SwapSpace API key out of the app and fills in the `userIp` field that
SwapSpace requires when an exchange is created.

## Run

    SWAPSPACE_API_KEY=your-key node server.js

Then set these lines in the wallet's `.env`:

    SWAPSPACE_BASE_URL=https://your-host/api/v2
    SWAPSPACE_API_KEY=

and build with:

    flutter run --dart-define-from-file=.env

Put it behind HTTPS (nginx, Caddy or a hosting platform) and set
`TRUST_PROXY=1` so the user's address is read from `X-Forwarded-For`. Leave it
unset if the server is exposed directly, otherwise callers can fake their IP.

## Local testing

A phone on your own network has a private address, which SwapSpace cannot use.
Set `DEV_USER_IP` to your public IP while testing. Android blocks plain `http`
by default, so use an HTTPS tunnel or hosting.

## Settings

| Variable | Meaning | Default |
| --- | --- | --- |
| `SWAPSPACE_API_KEY` | required | |
| `PORT` | listening port | 8787 |
| `TRUST_PROXY` | read `X-Forwarded-For` | off |
| `DEV_USER_IP` | fixed user IP, testing only | |
| `LIMIT_PER_MINUTE` | requests per IP per minute | 120 |

The proxy has no login: anyone who finds it can use your partner account within
the rate limit. Keep `SWAPSPACE_API_KEY` empty in the wallet's `.env` only once
the proxy is working: the app needs the key while `SWAPSPACE_BASE_URL` points at
SwapSpace itself.
