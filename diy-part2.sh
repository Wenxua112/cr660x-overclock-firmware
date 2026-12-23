#!/bin/bash
set -e
PATCH_DIR="target/linux/ramips/patches-6.6"
[ -d "$PATCH_DIR" ] || { echo "::error::$PATCH_DIR not found"; exit 1; }
cat > "$PATCH_DIR/999-mt7621-overclock-1000mhz.patch" <<'PATCHEOF'
--- a/drivers/clk/ralink/clk-mt7621.c
+++ b/drivers/clk/ralink/clk-mt7621.c
@@ -370,6 +370,19 @@
 		goto free_clk_priv;
 	}
 
+	/* Overclock MT7621 CPU to 1000MHz: FBDIV=49, (49+1)*20MHz */
+	{
+		u32 clkcfg;
+
+		regmap_read(priv->sysc, SYSC_REG_CLKCFG0, &clkcfg);
+		if (FIELD_GET(CPU_CLK_SEL_MASK, clkcfg) == 1) {
+			regmap_update_bits(priv->memc, MEMC_REG_CPU_PLL,
+					   CPU_PLL_FBDIV_MASK,
+					   FIELD_PREP(CPU_PLL_FBDIV_MASK, 49));
+			pr_info("mt7621: CPU PLL FBDIV set to 49 (1000MHz overclock)\n");
+		}
+	}
+
 	count = ARRAY_SIZE(mt7621_clks_base) +
 		ARRAY_SIZE(mt7621_fixed_clks) + ARRAY_SIZE(mt7621_gates);
 	clk_data = kzalloc(struct_size(clk_data, hws, count), GFP_KERNEL);
PATCHEOF
grep -q 'FBDIV set to 49' "$PATCH_DIR/999-mt7621-overclock-1000mhz.patch" || { echo "::error::overclock patch not written"; exit 1; }
echo "overclock patch ready"
