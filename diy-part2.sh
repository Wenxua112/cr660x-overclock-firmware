#!/bin/bash
set -e
grep -q '0x312' target/linux/ramips/patches-5.10/322-mt7621-fix-cpu-clk-add-clkdev.patch || { echo "::error::overclock 0x312 not found in 322 patch"; exit 1; }
echo "overclock patch present"
