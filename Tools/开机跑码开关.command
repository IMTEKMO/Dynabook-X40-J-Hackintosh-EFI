#!/usr/bin/python3 -I
import os, sys, re, plistlib, subprocess as sp, tempfile
from pathlib import Path
from datetime import datetime

UUID = 'F178E639-4408-463B-A87B-BFB25DC9E94F'
GUID = '7C436110-AB2A-4BBB-A880-FE41995C9F82'
DISK = '/usr/sbin/diskutil'
def check(value, message):
    if not value:
        raise RuntimeError(message)

def info():
    d = plistlib.loads(sp.check_output([DISK,'info','-plist',UUID]))
    check(d.get('DiskUUID') == UUID and d.get('Internal') and d.get('Content') == 'EFI','目标分区不匹配，已停止。')
    return d

def args(data):
    return plistlib.loads(data)['NVRAM']['Add'][GUID]['boot-args']

def change(data, enable):
    d = plistlib.loads(data)
    check(d['Misc']['Security']['Vault'] == 'Optional','配置已启用 Vault，停止修改。')
    nv = d['NVRAM']
    check('boot-args' in nv['Delete'][GUID], '启动参数写入方式发生变化，停止修改。')
    old = args(data)
    if ('-v' in old.split()) == enable:
        return data
    new = old.rstrip()+' -v' if enable else re.sub(r'(?<!\S)-v(?!\S)\s*','',old).rstrip()
    key = b'<string>'+old.encode()+b'</string>'
    check(data.count(key)==1,'配置格式发生变化，停止修改。')
    updated = data.replace(key,b'<string>'+new.encode()+b'</string>')
    nv['Add'][GUID]['boot-args'] = new
    check(plistlib.loads(updated)==d and [x for x in old.split() if x!='-v']==[x for x in new.split() if x!='-v'],'差异校验失败。')
    return updated

def write(p, data):
    with tempfile.NamedTemporaryFile(dir=p.parent,delete=False,suffix='.tmp') as f:
        tmp = Path(f.name)
        f.write(data)
        f.flush()
        os.fsync(f.fileno())
    try:
        sp.run(['/usr/bin/plutil','-lint','-s',str(tmp)],check=True)
        check(tmp.read_bytes()==data,'临时文件校验失败。')
        os.replace(tmp,p)
        sp.run(['/bin/sync'],check=True)
        check(p.read_bytes()==data,'写入校验失败。')
    finally:
        tmp.unlink(missing_ok=True)

def apply(root, choice):
    p = root/'EFI/OC/config.plist'
    data = p.read_bytes()
    print('EFI 配置中的跑码状态为', '开启' if '-v' in args(data).split() else '关闭')
    if choice == '3':
        return
    updated = change(data,choice=='1')
    if updated == data:
        print('已经是所选状态，无需修改。')
        return
    folder = root/'VerboseBackups'
    folder.mkdir(exist_ok=True)
    backup = folder/datetime.now().strftime('config-%Y%m%d-%H%M%S-%f.plist')
    with backup.open('xb') as f:
        f.write(data)
    sp.run(['/bin/sync'],check=True)
    check(backup.read_bytes()==data and p.read_bytes()==data,'备份或源文件校验失败。')
    print('EFI 分区内的原配置备份为',backup.relative_to(root))
    try:
        write(p,updated)
    except BaseException:
        if not p.exists() or p.read_bytes()!=data:
            write(p,data)
        raise
    print('已开启跑码。' if choice=='1' else '已关闭跑码。','写入校验通过，下次启动生效。')

def main():
    print('OpenCore 开机跑码开关  ·  本机内置 EFI\n只控制 macOS 的 -v 参数，保留启动菜单。')
    print('1  开启跑码\n2  关闭跑码\n3  查看 EFI 配置\n0  退出')
    choice = input('输入数字并回车  ').strip()
    if choice not in ('1','2','3'):
        return
    mounted = bool(info().get('MountPoint'))
    if not mounted:
        print('请在 macOS 认证窗口中授权挂载 EFI。',flush=True)
        sp.run(['/usr/bin/osascript','-e','do shell script "/usr/sbin/diskutil mount '+UUID+'" with administrator privileges'],check=True)
    try:
        path = info().get('MountPoint')
        check(path and path.startswith('/Volumes/') and os.path.ismount(path),'无法确认 EFI 挂载点。')
        apply(Path(path),choice)
    finally:
        if not mounted and sp.run([DISK,'unmount',UUID]).returncode:
            print('EFI 仍挂载，请在访达中推出。')

if __name__=='__main__':
    os.umask(0o077)
    try:
        main()
    except (Exception, KeyboardInterrupt) as e:
        print('操作未完成，请检查提示。',e)
    if sys.stdin.isatty():
        input('按回车结束  ')
