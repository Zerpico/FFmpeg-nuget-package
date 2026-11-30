TARGET=linux64
DEPENDENCY_RECIPES+=(50-amf.sh 50-ffnvcodec.sh 50-libvpl.sh 50-vaapi/)
# libva is adapted to use DRM only, without X11 dependencies.
ENCODERS_ENABLE+=(h264_nvenc hevc_nvenc h264_qsv hevc_qsv mjpeg_qsv
    h264_vaapi hevc_vaapi vp8_vaapi vp9_vaapi mjpeg_vaapi mpeg2_vaapi
    h264_amf hevc_amf
    av1_nvenc av1_qsv av1_vaapi av1_amf)
FILTERS_ENABLE+=(hwupload_cuda scale_cuda scale_qsv vpp_qsv scale_vaapi
    overlay_cuda overlay_qsv overlay_vaapi yadif_cuda bwdif_cuda
    deinterlace_qsv deinterlace_vaapi transpose_cuda transpose_vaapi
    thumbnail_cuda tonemap_cuda tonemap_vaapi procamp_vaapi denoise_vaapi
    sharpness_vaapi pad_vaapi)
INDEVS_ENABLE=(v4l2 alsa fbdev lavfi)
OUTDEVS_ENABLE+=(fbdev)
