#!/bin/sh
# usage: ./run.sh, checks the kickstart copy at 85MHz and at 28MHz (FLASH_CLK28)
cd "$(dirname "$0")"
for c in 0 1; do for o in 1 3 5 8 12; do for i in 0 2 4 6 10 15; do
  iverilog -g2012 -P tb_flash.CLK28=$c -P tb_flash.TOUT=$o.0 -P tb_flash.TIN=$i.0 -o tb_flash.vvp tb_flash.v ../../src/misc/flash_dspi.v && \
  vvp -n tb_flash.vvp | grep CLK28
done; done; done
rm -f tb_flash.vvp
