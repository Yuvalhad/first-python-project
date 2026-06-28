import 'package:spotify_sdk/spotify_sdk.dart';

/// Thin wrapper around the Spotify App Remote SDK for starting and stopping
/// the alarm music on iOS and Android.
///
/// Controlling playback requires the Spotify app to be installed and a
/// **Spotify Premium** account. Set [clientId] / [redirectUrl] to match the
/// app you registered at https://developer.spotify.com/dashboard.
class SpotifyService {
  SpotifyService({required this.clientId, required this.redirectUrl});

  final String clientId;
  final String redirectUrl;

  bool _connected = false;

  /// Connect to the Spotify app (launches/authorizes it if needed).
  Future<bool> connect() async {
    try {
      _connected = await SpotifySdk.connectToSpotifyRemote(
        clientId: clientId,
        redirectUrl: redirectUrl,
      );
      return _connected;
    } catch (_) {
      _connected = false;
      return false;
    }
  }

  /// Start playing [spotifyUri] (playlist/album/track) at high volume.
  Future<bool> play(String spotifyUri) async {
    if (!_connected && !await connect()) return false;
    try {
      await SpotifySdk.play(spotifyUri: spotifyUri);
      await SpotifySdk.setShuffle(shuffle: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> pause() async {
    try {
      await SpotifySdk.pause();
    } catch (_) {
      // Ignore — caller falls back to silence anyway.
    }
  }

  Future<void> disconnect() async {
    try {
      await SpotifySdk.disconnect();
    } catch (_) {
      // Ignore.
    }
    _connected = false;
  }
}
