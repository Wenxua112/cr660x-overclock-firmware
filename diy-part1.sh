#!/bin/bash
# diy-part1：在 feeds update/install 之前执行，工作目录是源码根目录。
# 默认什么都不做。Heleguo 源码自带 feeds 内容未确认，
# 追加第三方 feed 前先确认不重名，并保留下面的防重复判断。
#
# 例：追加 helloworld feed（需要时取消注释）
# grep -q 'helloworld' feeds.conf.default || \
#   echo 'src-git helloworld https://github.com/fw876/helloworld' >> feeds.conf.default
