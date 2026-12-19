#!/bin/bash
# diy-part2：在 feeds 安装后、编译前执行，工作目录是源码根目录。
set -e

# --- OpenClash：源码/feeds 里已有就用已有的，没有才拉官方仓库 ---
# （vernesong/OpenClash 仓库根目录下是 luci-app-openclash 子目录，
#   按官方说明把该子目录拷进 package/ 随固件编译。）
if [ ! -d package/feeds/luci/luci-app-openclash ] && \
   [ ! -d package/luci-app-openclash ]; then
  git clone --depth 1 https://github.com/vernesong/OpenClash.git /tmp/openclash-src
  cp -r /tmp/openclash-src/luci-app-openclash package/luci-app-openclash
  rm -rf /tmp/openclash-src
fi

# --- CPU 超频到 1000MHz（880 -> 1000）---
# 原理（2026-12-19 核对 hugcabbage/shared-lede 的 1100MHz 实现）：
# 内核补丁 322-mt7621-fix-cpu-clk-add-clkdev.patch 在早期时钟初始化时
# 写 CPU PLL 寄存器。写入值低 11 位中 FBDIV 在 bit[10:4]，
# 频率 = (FBDIV+1) * 20MHz（同一晶振/ffiv/ffrac 下）：
#   0x362 -> FBDIV=54 -> 55*20 = 1100MHz（社区原版）
#   0x312 -> FBDIV=49 -> 50*20 = 1000MHz（我们要的）
# 只适用于 5.10 内核 + MT7621；Heleguo/lede 正是 5.10 + CR660X。
# 前提：bootloader 留下的 clk_sel==1 才会写 PLL，刷好后看启动日志
# cpu clk / bogomips 验证是否真的 1000MHz。
PATCH_DIR="target/linux/ramips/patches-5.10"
if [ ! -d "$PATCH_DIR" ]; then
  echo "::error::$PATCH_DIR not found - kernel is not 5.10, overclock patch does not apply. Aborting."
  exit 1
fi
EXISTING="$(grep -rl 'ralink_clk_init' "$PATCH_DIR" 2>/dev/null | head -n1 || true)"
if [ -n "$EXISTING" ]; then
  # 源码已自带同类补丁：只改 PLL 写入值，绝不叠加第二份（会重复定义）
  echo "Existing cpu-clk patch found: $EXISTING"
  grep -n 'pll |=' "$EXISTING" || true
  sed -i -E 's/pll \|= \(0x[0-9a-fA-F]+\);/pll |= (0x312);/' "$EXISTING"
else
  # 源码没有：取社区补丁，改成 1000MHz 后放进 patches-5.10。
  # 若补丁上下文与 Heleguo 内核对不上，编译会在打补丁阶段直接失败，
  # 不会产出固件，属于安全失败。
  git clone --depth 1 https://github.com/hugcabbage/shared-lede.git /tmp/shared-lede
  cp /tmp/shared-lede/extra-files/322-mt7621-fix-cpu-clk-add-clkdev.patch "$PATCH_DIR/"
  rm -rf /tmp/shared-lede
  sed -i 's/pll |= (0x362);/pll |= (0x312);/' \
    "$PATCH_DIR/322-mt7621-fix-cpu-clk-add-clkdev.patch"
  EXISTING="$PATCH_DIR/322-mt7621-fix-cpu-clk-add-clkdev.patch"
fi
if ! grep -q 'pll |= (0x312);' "$EXISTING"; then
  echo "::error::Overclock value 0x312 (1000MHz) not present in $EXISTING after edit. Aborting."
  grep -n 'pll |=' "$EXISTING" || true
  exit 1
fi
echo "CPU overclock patch ready (1000MHz): $EXISTING"
