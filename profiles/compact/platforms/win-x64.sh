TARGET=win64
# FFmpeg HTTPS uses Schannel; SRT uses the common static OpenSSL dependency.
DEPENDENCY_RECIPES+=(50-schannel.sh 50-amf.sh 50-ffnvcodec.sh 50-libvpl.sh 50-dxva.sh)
ENCODERS_ENABLE+=(h264_nvenc hevc_nvenc h264_qsv hevc_qsv mjpeg_qsv h264_amf hevc_amf
    av1_nvenc av1_qsv av1_amf av1_d3d12va)
FILTERS_ENABLE+=(hwupload_cuda scale_cuda scale_qsv vpp_qsv overlay_cuda
    overlay_qsv yadif_cuda bwdif_cuda deinterlace_qsv transpose_cuda
    thumbnail_cuda tonemap_cuda)
INDEVS_ENABLE=(dshow gdigrab vfwcap lavfi)
