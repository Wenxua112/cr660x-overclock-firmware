#!/bin/bash
set -e
grep -q '0x312' target/linux/ramips/patches-5.10/322-mt7621-fix-cpu-clk-add-clkdev.patch || { echo "::error::overclock 0x312 not found in 322 patch"; exit 1; }
echo "overclock patch present"
sed -i 's/CGO_ENABLED=1/CGO_ENABLED=0/' feeds/packages/lang/golang/golang-package.mk
sed -i '/-linkmode external/d' feeds/packages/lang/golang/golang-package.mk
grep -n 'CGO_ENABLED' feeds/packages/lang/golang/golang-package.mk
grep -n 'linkmode' feeds/packages/lang/golang/golang-package.mk || echo "linkmode external removed"
