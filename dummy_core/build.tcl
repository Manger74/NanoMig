# command line build: gw_sh build.tcl
# The result is impl/pnr/dummy_tang_nano20k.fs and .bin

set_device GW2AR-LV18QN88C8/I7 -device_version C -name GW2AR-18C

# logo.vh contains defines and has to come first
add_file src/logo.vh
add_file src/top.sv
add_file src/amigaclks.v
add_file src/logo.v
add_file src/sysctrl.v
add_file src/hid.v
add_file src/mcu_spi.v
add_file src/osd_u8g2.v
add_file src/sd_card.v
add_file src/sd_rw.v
add_file src/sdcmd_ctrl.v
add_file src/sector_dpram.v
add_file src/ws2812.v
add_file src/hdmi/audio_clock_regeneration_packet.sv
add_file src/hdmi/audio_info_frame.sv
add_file src/hdmi/audio_sample_packet.sv
add_file src/hdmi/auxiliary_video_information_info_frame.sv
add_file src/hdmi/hdmi.sv
add_file src/hdmi/packet_assembler.sv
add_file src/hdmi/packet_picker.sv
add_file src/hdmi/serializer.sv
add_file src/hdmi/source_product_description_info_frame.sv
add_file src/hdmi/tmds_channel.sv
add_file src/logo.hex
add_file src/logo_palette.mem
add_file src/dummy_xml.hex
add_file src/dummy.cst
add_file src/dummy.sdc

set_option -output_base_name dummy_tang_nano20k
set_option -synthesis_tool gowinsynthesis
set_option -verilog_std sysv2017
set_option -top_module top
set_option -cst_warn_to_error 1
set_option -use_mspi_as_gpio 1
set_option -use_sspi_as_gpio 1
# must stay 0, the Companion loads cores via JTAG
set_option -use_jtag_as_gpio 0
set_option -loading_rate 25.000
set_option -multi_boot 0
set_option -mspi_jump 0

run all
