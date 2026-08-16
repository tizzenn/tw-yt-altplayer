# TW-YT-AltPlayer

Panel para ver en una sola pantalla quién está en directo entre tus
streamers de Twitch y YouTube favoritos, y abrir el stream con un clic.
Sin frameworks: un `.html` de un solo fichero servido por un pequeño
servidor local (hace falta un servidor, no vale abrir el `.html` directo,
porque el login de Twitch exige una Redirect URL `http://localhost:PUERTO`).

## Arrancar

- **Linux**: `python3 tw-yt-altplayer.py`
- **Windows**: doble clic en `TW-YT-AltPlayer.bat`

Se abre solo en el navegador (Firefox si lo encuentra) en
`http://localhost:8777`.

## Configurar tus claves de API

El servidor necesita credenciales propias de Twitch y YouTube para
consultar en directo quién está en emisión. Cópialas de tu propia cuenta:

1. Copia `twyt-secrets.example.json` a `twyt-secrets.json` (mismo sitio,
   junto al `.html`).
2. Twitch: crea una app en <https://dev.twitch.tv/console/apps> y pon ahí
   `Client ID` y `Client Secret`.
3. YouTube: crea una API key de "YouTube Data API v3" en
   <https://console.cloud.google.com/apis/credentials> y ponla en
   `youtubeApiKey`.

`twyt-secrets.json` no se sube al repositorio (está en `.gitignore`):
son credenciales tuyas, personales.

## Tus preferencias

`twyt-settings.json` se crea solo la primera vez que cambias algo (modo
teatro/navegador por streamer, canal de YouTube). Tampoco se sube al
repositorio.
