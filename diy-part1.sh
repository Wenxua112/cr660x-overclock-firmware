#!/bin/bash
# diy-part1：在 feeds update/install 之前执行，工作目录是源码根目录。
# PassWall 官方要求把两个 feed 插到 feeds.conf.default 顶部（优先于自带 feeds）。
grep -q 'passwall_packages' feeds.conf.default || \
  sed -i '1i src-git passwall_packages https://github.com/Openwrt-Passwall/openwrt-passwall-packages.git;main' feeds.conf.default
grep -q 'passwall_luci' feeds.conf.default || \
  sed -i '2i src-git passwall_luci https://github.com/Openwrt-Passwall/openwrt-passwall.git;main' feeds.conf.default
head -5 feeds.conf.default
