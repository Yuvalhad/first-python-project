/// App configuration.
///
/// Replace these with the values from your Spotify app
/// (https://developer.spotify.com/dashboard). The redirect URL must also be
/// registered there and wired into the native platforms — see README.md.
///
/// You can override these at build time without editing the file:
///   flutter run --dart-define=SPOTIFY_CLIENT_ID=xxxx \
///               --dart-define=SPOTIFY_REDIRECT_URL=squatalarm://callback
const String spotifyClientId = String.fromEnvironment(
  'SPOTIFY_CLIENT_ID',
  defaultValue: 'YOUR_SPOTIFY_CLIENT_ID',
);

const String spotifyRedirectUrl = String.fromEnvironment(
  'SPOTIFY_REDIRECT_URL',
  defaultValue: 'squatalarm://callback',
);
