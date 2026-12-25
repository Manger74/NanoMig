# real time clock test: time as sent by the FPGA Companion through sysctrl.v
# into the clock registers, then second, day, month and leap year rollovers

all:
	sed -n '/^module minimig_rtc/,/^endmodule/p' ../../src/minimig-aga/minimig.v > minimig_rtc.v
	iverilog -g2012 -DENABLE_RTC -s tb_rtc -o tb_rtc tb_rtc.v ../../src/misc/sysctrl.v minimig_rtc.v
	# sysctrl.v loads amiga_xml.hex from the current directory
	cd ../../src/lattice/icepi-zero && vvp -n $(CURDIR)/tb_rtc

clean:
	rm -f tb_rtc minimig_rtc.v
