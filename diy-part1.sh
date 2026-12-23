#!/bin/bash
set -e
if [ ! -d package/luci-app-turboacc ]; then
  git clone --depth 1 -b luci https://github.com/chenmozhijin/turboacc.git /tmp/turboacc-src
  cp -r /tmp/turboacc-src/luci-app-turboacc package/luci-app-turboacc
  rm -rf /tmp/turboacc-src
fi
ls package/luci-app-turboacc/Makefile
