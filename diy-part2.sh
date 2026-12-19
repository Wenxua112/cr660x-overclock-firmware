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
#
# 2026-12-19 实测：Heleguo 自带的 322 补丁是只读版，只有
# "pll = rt_memc_r32(MEMC_REG_CPU_PLL);" 读 PLL 算频率，没有写 PLL
# 的行（FBDIV SHIFT 4 / MASK 0x7f，PREDIV SHIFT 12 / MASK 0x3）。
# 社区版在此基础上多 4 行写 PLL + 延时，且声明行多一个变量 i。
# 因此在 Heleguo 原版 322 补丁内原地插入这 4 行（0x362 改 0x312），
# 其余上下文一字不动，保证后续 325 补丁仍可应用。
# 注意：绝不能用 grep -rl 'ralink_clk_init' 找补丁文件——325 补丁的
# 上下文行也含 ralink_clk_init()，曾误命中并覆盖 325 导致编译失败。
# 这里精确指定 322 文件名。
PATCH_DIR="target/linux/ramips/patches-5.10"
PATCH_FILE="$PATCH_DIR/322-mt7621-fix-cpu-clk-add-clkdev.patch"
if [ ! -d "$PATCH_DIR" ]; then
  echo "::error::$PATCH_DIR not found - kernel is not 5.10, overclock patch does not apply. Aborting."
  exit 1
fi
if [ -f "$PATCH_FILE" ]; then
  echo "Existing cpu-clk patch: $PATCH_FILE"
  echo "--- PLL/FBDIV lines before edit ---"
  grep -nE 'PLL|FBDIV|pll' "$PATCH_FILE" || true
  if grep -q 'pll |= (0x' "$PATCH_FILE"; then
    # 已是带写入的超频版：只改 PLL 写入值到 1000MHz
    sed -i -E 's/pll \|= \(0x[0-9a-fA-F]+\);/pll |= (0x312);/' "$PATCH_FILE"
  else
    # 只读版：在原补丁内插入写 PLL 的 4 行，同步修正 hunk 行数。
    python3 - "$PATCH_FILE" <<'PYEOF'
import re, sys
path = sys.argv[1]
lines = open(path).read().splitlines(keepends=True)
decl_old = "+\tu32 pll, prediv, fbdiv;\n"
decl_new = "+\tu32 pll, prediv, fbdiv, i;\n"
read_line = "+\t\tpll = rt_memc_r32(MEMC_REG_CPU_PLL);\n"
insert = [
    "+\t\tpll &= ~(0x7ff);\n",
    "+\t\tpll |= (0x312);\n",
    "+\t\trt_memc_w32(pll,MEMC_REG_CPU_PLL);\n",
    "+\t\tfor(i=0;i<1024;i++);\n",
]
if decl_old not in lines:
    sys.exit("declaration line not found in patch, aborting")
if read_line not in lines:
    sys.exit("PLL read line not found in patch, aborting")
lines[lines.index(decl_old)] = decl_new
idx = lines.index(read_line)
# 找到插入点所属 hunk 的头，把新侧行数 +4
for j in range(idx, -1, -1):
    m = re.match(r"(@@ -\d+(?:,\d+)? \+\d+)(?:,(\d+))?( @@.*)", lines[j])
    if m:
        count = int(m.group(2)) if m.group(2) else 1
        lines[j] = "%s,%d%s" % (m.group(1), count + len(insert), m.group(3))
        if not lines[j].endswith("\n"):
            lines[j] += "\n"
        break
else:
    sys.exit("hunk header not found, aborting")
lines[idx + 1:idx + 1] = insert
open(path, "w").writelines(lines)
print("Inserted PLL write (0x312 = 1000MHz) into", path)
PYEOF
  fi
else
  # 源码没有 322：取社区补丁，改成 1000MHz 后放进 patches-5.10。
  git clone --depth 1 https://github.com/hugcabbage/shared-lede.git /tmp/shared-lede
  cp /tmp/shared-lede/extra-files/322-mt7621-fix-cpu-clk-add-clkdev.patch "$PATCH_DIR/"
  rm -rf /tmp/shared-lede
  echo "--- PLL/FBDIV lines before edit ---"
  grep -nE 'PLL|FBDIV|pll' "$PATCH_FILE" || true
  sed -i 's/pll |= (0x362);/pll |= (0x312);/' "$PATCH_FILE"
fi
echo "--- PLL/FBDIV lines after edit ---"
grep -nE 'PLL|FBDIV|pll' "$PATCH_FILE" || true
if ! grep -q 'pll |= (0x312);' "$PATCH_FILE" || \
   ! grep -q 'rt_memc_w32(pll,MEMC_REG_CPU_PLL);' "$PATCH_FILE"; then
  echo "::error::Overclock write 0x312 (1000MHz) not present in $PATCH_FILE after edit. Aborting."
  grep -n 'pll' "$PATCH_FILE" || true
  exit 1
fi
echo "CPU overclock patch ready (1000MHz): $PATCH_FILE"
