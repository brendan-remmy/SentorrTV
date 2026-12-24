/// Hardware video decoding mode passed to libmpv (`hwdec`).
///
/// Android TV devices (especially MediaTek and Amlogic SoCs) can show
/// stride/chroma corruption under `mediacodec-copy` on cropped resolutions
/// such as `1920x804`. Switching to `mediacodec` (surface) or `software`
/// avoids that copy path.
enum VideoDecoderMode {
  /// Default for the platform (`mediacodec` on Android TV; mpv default elsewhere).
  auto('Auto'),

  /// Android MediaCodec surface/zero-copy decoding (`hwdec=mediacodec`).
  mediacodec('MediaCodec'),

  /// Android MediaCodec frame-copy decoding (`hwdec=mediacodec-copy`).
  mediacodecCopy('MediaCodec copy'),

  /// CPU software decoding (`hwdec=no`).
  software('Software');

  const VideoDecoderMode(this.label);

  final String label;

  /// The libmpv `hwdec` property value for this mode.
  String hwdecValue({bool isAndroidTv = false}) => switch (this) {
    VideoDecoderMode.auto => isAndroidTv ? 'mediacodec' : 'auto',
    VideoDecoderMode.mediacodec => 'mediacodec',
    VideoDecoderMode.mediacodecCopy => 'mediacodec-copy',
    VideoDecoderMode.software => 'no',
  };

  /// The next mode in the cycle, useful for quick A/B testing on a TV remote.
  VideoDecoderMode get next {
    final values = VideoDecoderMode.values;
    return values[(index + 1) % values.length];
  }
}
