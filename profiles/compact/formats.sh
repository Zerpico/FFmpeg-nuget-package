MUXERS_ENABLE=(
    matroska webm mp4 mov ipod m4v mpegts hls dash segment stream_segment
    adts mp3 ac3 eac3 flac wav ogg opus avi asf asf_stream
    image2 image2pipe mjpeg rawvideo h264 hevc ivf obu mpeg1video mpeg2video
    srt ass webvtt null data pcm_s16le framecrc framemd5 md5 tee fifo rtp rtsp
)
PROTOCOLS_ENABLE=(
    file pipe fd crypto data concat concatf subfile
    http https httpproxy tls tcp udp udplite rtp srtp libsrt
)
