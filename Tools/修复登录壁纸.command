#!/bin/zsh -f
# 只允许登录服务读取本机当前用户的登录壁纸。不会改动桌面、EFI 或 Preboot。
echo "请先在系统设置中选好墙纸，等导出完成后运行。"
echo "系统将请求管理员认证，以检查并修复登录壁纸读取权限。"
/usr/bin/osascript <<'APPLESCRIPT'
set repair to "set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH
user=$(/usr/bin/stat -f %Su /dev/console)
[ -n \"$user\" ] && [ \"$user\" != root ] || exit 2
record=$(/usr/bin/dscl . -read \"/Users/$user\" GeneratedUID) || exit 2
u=${record#GeneratedUID: }
[ -n \"$u\" ] && [ \"$u\" != \"$record\" ] || exit 2
cd /private/var/db
p=Wallpapers/$u
f=$p/Wallpaper.png
for x in Wallpapers $p $f; do
 [ ! -L $x ] && [ \"$(stat -f %u $x)\" = 0 ] || exit 3
done
[ -d Wallpapers ] && [ -d $p ] && [ -f $f ] && [ \"$(stat -f %l $f)\" = 1 ] || exit 4
file $f | grep -q 'PNG image data' || exit 5
canread() { sudo -n -u _securityagent /bin/cat /private/var/db/$f >/dev/null 2>&1; }
if canread; then
 if sudo -n -u _securityagent /bin/test -w /private/var/db/$f; then exit 7; fi
 echo '已核实登录服务可读、不可写，无需重复修改。'; exit 0; fi
a=0; b=0; c=0
rollback() {
 if [ $c = 1 ]; then chmod -a 'user:_securityagent allow read,readattr' $f || true; fi
 if [ $b = 1 ]; then chmod -a 'user:_securityagent allow search' $p || true; fi
 if [ $a = 1 ]; then chmod -a 'user:_securityagent allow search' Wallpapers || true; fi
}
trap rollback EXIT
if ! sudo -n -u _securityagent /bin/test -x /private/var/db/Wallpapers; then
 chmod +a 'user:_securityagent allow search' Wallpapers
 a=1
fi
if ! sudo -n -u _securityagent /bin/test -x /private/var/db/$p; then
 chmod +a 'user:_securityagent allow search' $p
 b=1
fi
if ! canread; then
 chmod +a 'user:_securityagent allow read,readattr' $f
 c=1
fi
canread || exit 6
sudo -n -u _securityagent /usr/bin/file /private/var/db/$f | cut -d: -f2-
if sudo -n -u _securityagent /bin/test -w /private/var/db/$f; then exit 7; fi
trap - EXIT
echo '已验证登录服务可读取图片且不可写入。'
exit 0"
do shell script repair with administrator privileges
APPLESCRIPT
result=$?
if (( result != 0 )); then echo "操作取消或未通过验证，请保留上面的错误信息。"; fi
if [[ -t 0 ]]; then read -r '?按回车关闭'; fi
exit $result
