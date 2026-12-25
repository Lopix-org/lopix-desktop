// Writes a program that compares every struct and constant of src/record/va.fsc
// with the installed headers of libva: make -f record-screen.mk record-shapes
#include <stdio.h>
#include <stddef.h>
#include <va/va.h>
#include <va/va_vpp.h>
#include <va/va_enc_h264.h>
#include <va/va_drmcommon.h>
#define S(o,T) printf("    same(sizeof(v.%s),%zu,\"%s\")\n",o,sizeof(T),o)
#define F(o,T,n,m) printf("    same(offsetof(v.%s,%s),%zu,\"%s.%s\")\n",o,n,offsetof(T,m),o,n)
#define C(n,x) printf("    same(v.%s as i64,%lld,\"%s\")\n",n,(long long)(x),n)
int main(void) {
    printf("import record.va as v\nimport std.testing\nfn same(ours: i64,theirs: i64,name: *const u8) { test_eq_i64(ours,theirs,name) }\nfn main() -> i64 {\n");
    S("ConfigAttrib",VAConfigAttrib);
    F("ConfigAttrib",VAConfigAttrib,"kind",type);
    F("ConfigAttrib",VAConfigAttrib,"value",value);
    S("SurfaceAttrib",VASurfaceAttrib);
    F("SurfaceAttrib",VASurfaceAttrib,"kind",type);
    F("SurfaceAttrib",VASurfaceAttrib,"flags",flags);
    F("SurfaceAttrib",VASurfaceAttrib,"value_kind",value.type);
    F("SurfaceAttrib",VASurfaceAttrib,"value",value.value);
    typedef __typeof__(((VADRMPRIMESurfaceDescriptor*)0)->objects[0]) O;typedef __typeof__(((VADRMPRIMESurfaceDescriptor*)0)->layers[0]) Y;
    S("Object",O);
    S("Layer",Y);
#define P VADRMPRIMESurfaceDescriptor
    S("Shared",P);
    F("Shared",P,"fourcc",fourcc);
    F("Shared",P,"width",width);
    F("Shared",P,"height",height);
    F("Shared",P,"objects",num_objects);
    F("Shared",P,"object",objects);
    F("Shared",P,"layers",num_layers);
    F("Shared",P,"layer",layers);
    F("Object",O,"fd",fd);
    F("Object",O,"size",size);
    F("Object",O,"modifier",drm_format_modifier);
    F("Layer",Y,"format",drm_format);
    F("Layer",Y,"planes",num_planes);
    F("Layer",Y,"object",object_index);
    F("Layer",Y,"offset",offset);
    F("Layer",Y,"pitch",pitch);
    S("Rect",VARectangle);
    F("Rect",VARectangle,"x",x);
    F("Rect",VARectangle,"y",y);
    F("Rect",VARectangle,"w",width);
    F("Rect",VARectangle,"h",height);
#define L VAProcColorProperties
    S("Colors",L);
    F("Colors",L,"place",chroma_sample_location);
    F("Colors",L,"range",color_range);
    F("Colors",L,"primaries",colour_primaries);
    F("Colors",L,"transfer",transfer_characteristics);
    F("Colors",L,"matrix",matrix_coefficients);
#define V VAProcPipelineParameterBuffer
#define G(n,m) F("Conversion",V,n,m)
    S("Conversion",V);
    G("surface",surface);
    G("from",surface_region);
    G("from_colors",surface_color_standard);
    G("to",output_region);
    G("background",output_background_color);
    G("to_colors",output_color_standard);
    G("flags",pipeline_flags);
    G("filter_flags",filter_flags);
    G("filters",filters);
    G("filter_count",num_filters);
    G("forward",forward_references);
    G("forward_count",num_forward_references);
    G("backward",backward_references);
    G("backward_count",num_backward_references);
    G("turn",rotation_state);
    G("blend",blend_state);
    G("mirror",mirror_state);
    G("more",additional_outputs);
    G("more_count",num_additional_outputs);
    G("input_flag",input_surface_flag);
    G("output_flag",output_surface_flag);
    G("from_exact",input_color_properties);
    G("to_exact",output_color_properties);
    G("mode",processing_mode);
    G("metadata",output_hdr_metadata);
#undef G
#define V2 VAEncSequenceParameterBufferH264
#define G(n,m) F("Sequence",V2,n,m)
    S("Sequence",V2);
    G("id",seq_parameter_set_id);
    G("level",level_idc);
    G("period",intra_period);
    G("key_period",intra_idr_period);
    G("step",ip_period);
    G("speed",bits_per_second);
    G("references",max_num_ref_frames);
    G("wide",picture_width_in_mbs);
    G("tall",picture_height_in_mbs);
    G("fields",seq_fields);
    G("deep",bit_depth_luma_minus8);
    G("deep_color",bit_depth_chroma_minus8);
    G("cycle",num_ref_frames_in_pic_order_cnt_cycle);
    G("other",offset_for_non_ref_pic);
    G("bottom",offset_for_top_to_bottom_field);
    G("offsets",offset_for_ref_frame);
    G("cropped",frame_cropping_flag);
    G("left",frame_crop_left_offset);
    G("right",frame_crop_right_offset);
    G("top",frame_crop_top_offset);
    G("below",frame_crop_bottom_offset);
    G("usable",vui_parameters_present_flag);
    G("usability",vui_fields);
    G("aspect",aspect_ratio_idc);
    G("aspect_w",sar_width);
    G("aspect_h",sar_height);
    G("units",num_units_in_tick);
    G("clock",time_scale);
#undef G
    S("Reference",VAPictureH264);
    F("Reference",VAPictureH264,"surface",picture_id);
    F("Reference",VAPictureH264,"number",frame_idx);
    F("Reference",VAPictureH264,"flags",flags);
    F("Reference",VAPictureH264,"top",TopFieldOrderCnt);
    F("Reference",VAPictureH264,"bottom",BottomFieldOrderCnt);
#define V3 VAEncPictureParameterBufferH264
#define G(n,m) F("Picture",V3,n,m)
    S("Picture",V3);
    G("now",CurrPic);
    G("earlier",ReferenceFrames);
    G("coded",coded_buf);
    G("picture_id",pic_parameter_set_id);
    G("sequence_id",seq_parameter_set_id);
    G("last",last_picture);
    G("number",frame_num);
    G("qp",pic_init_qp);
    G("forward",num_ref_idx_l0_active_minus1);
    G("backward",num_ref_idx_l1_active_minus1);
    G("color_qp",chroma_qp_index_offset);
    G("color_qp_2",second_chroma_qp_index_offset);
    G("fields",pic_fields);
#undef G
#define V4 VAEncSliceParameterBufferH264
#define G(n,m) F("Slice",V4,n,m)
    S("Slice",V4);
    G("first",macroblock_address);
    G("blocks",num_macroblocks);
    G("info",macroblock_info);
    G("kind",slice_type);
    G("picture_id",pic_parameter_set_id);
    G("key_id",idr_pic_id);
    G("order",pic_order_cnt_lsb);
    G("bottom",delta_pic_order_cnt_bottom);
    G("delta",delta_pic_order_cnt);
    G("direct",direct_spatial_mv_pred_flag);
    G("changed",num_ref_idx_active_override_flag);
    G("forward",num_ref_idx_l0_active_minus1);
    G("backward",num_ref_idx_l1_active_minus1);
    G("list0",RefPicList0);
    G("list1",RefPicList1);
    G("weights",luma_log2_weight_denom);
    G("table",cabac_init_idc);
    G("qp",slice_qp_delta);
    G("plain",disable_deblocking_filter_idc);
    G("alpha",slice_alpha_c0_offset_div2);
    G("beta",slice_beta_offset_div2);
#undef G
    S("HeadInfo",VAEncPackedHeaderParameterBuffer);
    F("HeadInfo",VAEncPackedHeaderParameterBuffer,"kind",type);
    F("HeadInfo",VAEncPackedHeaderParameterBuffer,"bits",bit_length);
    F("HeadInfo",VAEncPackedHeaderParameterBuffer,"escaped",has_emulation_bytes);
#define V5 VACodedBufferSegment
#define G(n,m) F("Segment",V5,n,m)
    S("Segment",V5);
    G("size",size);
    G("bit",bit_offset);
    G("status",status);
    G("data",buf);
    G("next",next);
#undef G
    S("Image",VAImage);
    F("Image",VAImage,"id",image_id);
    F("Image",VAImage,"format",format);
    F("Image",VAImage,"buffer",buf);
    F("Image",VAImage,"width",width);
    F("Image",VAImage,"height",height);
    F("Image",VAImage,"size",data_size);
    F("Image",VAImage,"planes",num_planes);
    F("Image",VAImage,"pitch",pitches);
    F("Image",VAImage,"offset",offsets);
    C("NONE_ID",(unsigned)VA_INVALID_ID);
    C("NOT_SUPPORTED",(unsigned)VA_ATTRIB_NOT_SUPPORTED);
    C("MAIN",VAProfileH264Main);
    C("HIGH",VAProfileH264High);
    C("SIMPLE",VAProfileH264ConstrainedBaseline);
    C("NO_PROFILE",VAProfileNone);
    C("ENCODE",VAEntrypointEncSlice);
    C("ENCODE_SMALL",VAEntrypointEncSliceLP);
    C("CONVERT",VAEntrypointVideoProc);
    C("FORMATS",VAConfigAttribRTFormat);
    C("CONTROL",VAConfigAttribRateControl);
    C("HEADERS",VAConfigAttribEncPackedHeaders);
    C("MOST_WIDE",VAConfigAttribMaxPictureWidth);
    C("MOST_TALL",VAConfigAttribMaxPictureHeight);
    C("YUV",VA_RT_FORMAT_YUV420);
    C("RGB",VA_RT_FORMAT_RGB32);
    C("FIXED_QUALITY",VA_RC_CQP);
    C("HEAD_SEQUENCE",VA_ENC_PACKED_HEADER_SEQUENCE);
    C("HEAD_SLICE",VA_ENC_PACKED_HEADER_SLICE);
    C("CODED",VAEncCodedBufferType);
    C("SEQUENCE",VAEncSequenceParameterBufferType);
    C("PICTURE",VAEncPictureParameterBufferType);
    C("SLICE",VAEncSliceParameterBufferType);
    C("HEAD_INFO",VAEncPackedHeaderParameterBufferType);
    C("HEAD_DATA",VAEncPackedHeaderDataBufferType);
    C("CONVERSION",VAProcPipelineParameterBufferType);
    C("PIXELS",VASurfaceAttribPixelFormat);
    C("MEMORY",VASurfaceAttribMemoryType);
    C("DESCRIPTOR",VASurfaceAttribExternalBufferDescriptor);
    C("SETTABLE",VA_SURFACE_ATTRIB_SETTABLE);
    C("NUMBER",VAGenericValueTypeInteger);
    C("POINTER",VAGenericValueTypePointer);
    C("DMABUF_2",VA_SURFACE_ATTRIB_MEM_TYPE_DRM_PRIME_2);
    C("NV12",VA_FOURCC_NV12);
    C("BGRX",VA_FOURCC_BGRX);
    C("BT709",VAProcColorStandardBT709);
    C("SRGB",VAProcColorStandardSRGB);
    C("SHORT_RANGE",VA_SOURCE_RANGE_REDUCED);
    C("FULL_RANGE",VA_SOURCE_RANGE_FULL);
    C("PICTURE_NONE",VA_PICTURE_H264_INVALID);
    C("PICTURE_KEPT",VA_PICTURE_H264_SHORT_TERM_REFERENCE);
    C("TOO_LARGE",VA_CODED_BUF_STATUS_SLICE_OVERFLOW_MASK);
    C("BROKEN",VA_CODED_BUF_STATUS_BAD_BITSTREAM);
    // Bit fields: the number with only this bit, as the compiler puts it.
    VAEncSequenceParameterBufferH264 q = { 0 };
    VAEncPictureParameterBufferH264 p = { 0 };
#define B(o,n,want) o.value = 0; o.bits.n = 1; printf("    same(%u,%lld,\"%s\")\n",o.value,(long long)(want),#n)
    B(q.seq_fields,chroma_format_idc,1); B(q.seq_fields,frame_mbs_only_flag,1 << 2); B(q.seq_fields,direct_8x8_inference_flag,1 << 5);
    B(q.seq_fields,log2_max_frame_num_minus4,1 << 6); B(q.seq_fields,log2_max_pic_order_cnt_lsb_minus4,1 << 12);
    B(q.vui_fields,timing_info_present_flag,2);
    B(p.pic_fields,idr_pic_flag,1); B(p.pic_fields,reference_pic_flag,1 << 1); B(p.pic_fields,entropy_coding_mode_flag,1 << 3);
    B(p.pic_fields,deblocking_filter_control_present_flag,1 << 9);
    // The kinds of a header, and whole pictures, which record.card writes as numbers.
    printf("    same(1,%d,\"head of a sequence\")\n    same(3,%d,\"head of a slice\")\n    same(1,%d,\"whole pictures\")\n",VAEncPackedHeaderSequence,VAEncPackedHeaderSlice,VA_PROGRESSIVE);
    printf("    return test_finish()\n}\n");
    return 0;
}
