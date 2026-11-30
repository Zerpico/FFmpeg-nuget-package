TARGET=linuxarm64
DEPENDENCY_RECIPES+=(
    45-libne10.sh
    50-vaapi/30-libpciaccess.sh 50-vaapi/40-libdrm.sh
    50-rkmpp.sh 50-rkrga.sh
)
ENCODERS_ENABLE+=(h264_rkmpp hevc_rkmpp mjpeg_rkmpp)
FILTERS_ENABLE+=(scale_rkrga vpp_rkrga overlay_rkrga)
INDEVS_ENABLE=(v4l2 alsa fbdev lavfi)
OUTDEVS_ENABLE+=(fbdev)
