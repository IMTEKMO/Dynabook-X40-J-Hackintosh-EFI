#!/bin/zsh
emulate -L zsh
if [[ $EUID == 0 || $EUID != $(/usr/bin/stat -f %u /dev/console) ]]; then
  echo "请用当前登录桌面的普通用户运行，勿用 sudo。"
  exit 1
fi
domain="gui/$EUID"
ctl=/bin/launchctl
"$ctl" print-disabled "$domain" >/dev/null || exit 1
result=0
for name in com.apple.mediaanalysisd com.apple.photoanalysisd; do
  target="$domain/$name"
  if ! "$ctl" enable "$target"; then
    echo "$name 设置失败"
    result=1
    continue
  fi
  if ! "$ctl" print "$target" >/dev/null 2>&1; then
    "$ctl" bootstrap "$domain" "/System/Library/LaunchAgents/$name.plist"
  fi
  if "$ctl" print "$target" >/dev/null 2>&1 &&
     "$ctl" print-disabled "$domain" | /usr/bin/grep -Fq "\"$name\" => enabled"; then
    echo "$name 已启用并加载，系统将按需运行" 
  else
    echo "$name 状态未确认，请注销后重新登录并检查。"
    result=1
  fi
done
exit $result
